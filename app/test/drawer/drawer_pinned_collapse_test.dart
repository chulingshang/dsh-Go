// The 置顶 heading folds only its own top-level rows. Pinning is host data and
// must survive the local presentation change, as must pins filed in folders.
//
//   flutter test test/drawer/drawer_pinned_collapse_test.dart

import 'dart:convert';

import 'package:dsh_app/state/drawer_view_state.dart';
import 'package:dsh_app/state/session_attention_state.dart';
import 'package:dsh_app/state/sessions_state.dart';
import 'package:dsh_app/state/workspaces_state.dart';
import 'package:dsh_app/ui/shell/drawer/drawer_list.dart';
import 'package:dsh_app/ui/shell/drawer/folder_header.dart';
import 'package:dsh_app/ui/shell/drawer/pinned_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shell/golden_harness.dart';
import 'support.dart';

const _storeKey = 'drawer.view.local.local';
const _pins = ['s1', 's2', 's3'];
const _closedView = DrawerView(
  loaded: true,
  pinnedCollapsed: true,
  folders: [
    DrawerFolder(id: 'f1', name: '工作', tint: 0, sessionIds: ['s3', 's4']),
  ],
);

class _PinnedWorkspaces extends WorkspacesController {
  @override
  WorkspacesState build() => const WorkspacesState(status: WorkspacesStatus.ready, pinnedSessionIds: _pins);

  int pinRequests = 0;
  int unpinRequests = 0;

  @override
  Future<void> pinSession(String sessionId) async {
    pinRequests++;
  }

  @override
  Future<void> unpinSession(String sessionId) async {
    unpinRequests++;
  }
}

Future<ProviderContainer> _pump(WidgetTester tester, DrawerView view, _PinnedWorkspaces workspaces) async {
  SharedPreferences.setMockInitialValues(storedView(view));
  await tester.pumpWidget(
    goldenApp(
      brightness: Brightness.light,
      overrides: [
        drawerScopeProvider.overrideWithValue(DrawerScope(sessions: sampleSessions(), bots: const [], scoped: false)),
        workspacesProvider.overrideWith(() => workspaces),
        currentSessionProvider.overrideWith(() => FakeCurrentSession(null)),
        pendingInteractionsProvider.overrideWith(() => FixedPending(const {})),
        unreadSessionIdsProvider.overrideWithValue(const {}),
      ],
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            height: 600,
            child: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: false),
                child: Consumer(
                  builder: (context, ref, _) {
                    // Wait for the stored view so folder membership never
                    // flashes as an unfiled row during this check.
                    if (!ref.watch(drawerViewProvider).loaded) return const SizedBox.shrink();
                    return DrawerConversationList(
                      now: sampleNow,
                      leading: const SizedBox(height: 44),
                      onOpen: (_) {},
                      onLongPress: (_) {},
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  return ProviderScope.containerOf(tester.element(find.byType(DrawerConversationList)));
}

Future<void> _finishAnimation(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump(const Duration(milliseconds: 450));
}

Finder _row(String id) => find.byKey(ValueKey('session-$id'));

Semantics _headerSemantics(WidgetTester tester) =>
    tester.widget(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == '置顶'));

double _chevronTurns(WidgetTester tester) => tester
    .widget<AnimatedRotation>(
      find.descendant(of: find.byType(DrawerPinnedHeader), matching: find.byType(AnimatedRotation)),
    )
    .turns;

void main() {
  testWidgets('tap folds top-level pins only; tap again restores them without unpinning', (tester) async {
    final workspaces = _PinnedWorkspaces();
    final container = await _pump(tester, sampleFolders, workspaces);
    final header = find.byType(DrawerPinnedHeader);
    expect(header, findsOneWidget);
    expect(find.descendant(of: header, matching: find.text('2')), findsOneWidget);
    expect(_row('s1'), findsOneWidget);
    expect(_row('s2'), findsOneWidget);
    expect(_row('s3'), findsOneWidget);
    expect(_chevronTurns(tester), 0);
    expect(_headerSemantics(tester).properties.button, isTrue);
    expect(_headerSemantics(tester).properties.expanded, isTrue);

    await tester.tap(header);
    await tester.pump();
    await _finishAnimation(tester);

    expect(container.read(drawerViewProvider).pinnedCollapsed, isTrue);
    expect(_row('s1'), findsNothing);
    expect(_row('s2'), findsNothing);
    // A pin inside an open folder stays visible; so does the folder pin mark.
    expect(_row('s3'), findsOneWidget);
    // Both folders keep their headers: 工作 is open and 学习 is already closed.
    expect(find.byType(DrawerFolderHeader), findsNWidgets(2));
    expect(find.byKey(const ValueKey('folder-f1')), findsOneWidget);
    expect(find.byKey(const ValueKey('folder-f2')), findsOneWidget);
    expect(header, findsOneWidget);
    expect(find.descendant(of: header, matching: find.text('2')), findsOneWidget);
    expect(_chevronTurns(tester), -0.25);
    expect(_headerSemantics(tester).properties.expanded, isFalse);
    expect(container.read(workspacesProvider).pinnedSessionIds, _pins);
    expect(workspaces.pinRequests, 0);
    expect(workspaces.unpinRequests, 0);
    final stored = DrawerView.fromJson(jsonDecode((await SharedPreferences.getInstance()).getString(_storeKey)!));
    expect(stored.pinnedCollapsed, isTrue);
    expect(stored.byId('f1')!.sessionIds, ['s3', 's4']);
    expect(stored.byId('f1')!.collapsed, isFalse);
    expect(stored.byId('f2')!.sessionIds, ['s7']);
    expect(stored.byId('f2')!.collapsed, isTrue);

    await tester.tap(header);
    await tester.pump();
    await _finishAnimation(tester);

    expect(container.read(drawerViewProvider).pinnedCollapsed, isFalse);
    expect(_row('s1'), findsOneWidget);
    expect(_row('s2'), findsOneWidget);
    expect(_row('s3'), findsOneWidget);
    expect(_chevronTurns(tester), 0);
    expect(_headerSemantics(tester).properties.expanded, isTrue);
    expect(container.read(workspacesProvider).pinnedSessionIds, _pins);
    expect(workspaces.pinRequests, 0);
    expect(workspaces.unpinRequests, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a stored folded section starts compact and still expands on tap', (tester) async {
    final workspaces = _PinnedWorkspaces();
    final container = await _pump(tester, _closedView, workspaces);
    expect(container.read(drawerViewProvider).pinnedCollapsed, isTrue);
    expect(find.byType(DrawerPinnedHeader), findsOneWidget);
    expect(_row('s1'), findsNothing);
    expect(_row('s2'), findsNothing);
    expect(_row('s3'), findsOneWidget);
    expect(_chevronTurns(tester), -0.25);
    expect(_headerSemantics(tester).properties.expanded, isFalse);

    await tester.tap(find.byType(DrawerPinnedHeader));
    await tester.pump();
    await _finishAnimation(tester);

    expect(container.read(drawerViewProvider).pinnedCollapsed, isFalse);
    expect(_row('s1'), findsOneWidget);
    expect(_row('s2'), findsOneWidget);
    expect(_row('s3'), findsOneWidget);
    expect(container.read(workspacesProvider).pinnedSessionIds, _pins);
    expect(tester.takeException(), isNull);
  });
}
