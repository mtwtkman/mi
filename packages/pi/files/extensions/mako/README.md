# Pi mako 通知

Pi 1.8.0 のグローバル拡張。自動検出されるので `settings.json` の変更は不要。
起動中の Pi には `/reload` で反映する。

- TUI で応答が正常に終わり、自動リトライやキュー処理も終わったときに完了通知。
- 拡張の対話ダイアログで入力・承認待ちになったときに要対応通知。
- ツールの途中経過、エラー、中断、非 TUI モードは通知しない。
  通常の返答に書かれた質問は要対応通知として区別できない。

`notify-send` とセッション D-Bus が必要。音には `canberra-gtk-play` と音声バックエンドが必要で、
`${XDG_CONFIG_HOME:-$HOME/.config}/opencode/plugins/mako/sounds/` の WAV を再利用する。
表示と再生は独立しており、一方が失敗しても Pi の動作は止まらない。

完了を緑、要対応を橙にするには、同梱の `mako.conf.example` を**ホスト側**の
`${XDG_CONFIG_HOME:-$HOME/.config}/mako/config` の末尾に追記し、`makoctl reload` を実行する。

```sh
node --test ~/.pi/agent/extensions/mako/index.test.mjs
cd ~/.pi/agent/extensions/mako
node --input-type=module -e 'import { desktopNotify } from "./index.ts"; console.log((await desktopNotify("action-required")).map(r => r.status))'
```
