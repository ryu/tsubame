# 0018. キーボード操作は入力の受け口と実行先を分ける

- 状態: 採用
- 記録日: 2026-12-10（元: `docs/architecture.md`）

## 決定

`keyboard_controller` は keydown をコマンドに変換して `keyboard:*` イベントを dispatch するだけで、操作は実行しない。操作は対象ペインのコントローラー（`feed_list` / `entry_list` / `entry_detail` / `pin` など）が `data-action` で受ける。配線は `app/views/home/index.html.erb` に集める。

例外は新規タブを開くコマンドで、outlet 経由で直接呼ぶ（[0003](0003-user-activation-for-new-tabs.md)）。ショートカットを足すときは、`commandMap` とヘルプダイアログの両方に書く（`test/conventions/stimulus_test.rb` が一致を検査する）。
