# Laravel Converse

- [イントロダクション](#introduction)
- [インストール](#installation)
- [設定](#configuration)
    - [Webフック](#webhooks)
    - [キュー](#queues)
    - [レート制限](#rate-limits)
    - [データベース、キャッシュ、ストレージ](#database-and-cache)
- [プラットフォーム](#platforms)
    - [Slack](#slack)
    - [Telegram](#telegram)
    - [GitHub](#github)
    - [Microsoft Teams](#microsoft-teams)
- [ボットの定義](#defining-bots)
    - [ターミナルでのチャット](#chatting-from-the-terminal)
    - [メッセージのデバウンス](#debouncing-messages)
    - [ミドルウェア](#middleware)
- [AIエージェント](#ai-agents)
    - [エージェントボット](#agent-bots)
    - [エージェントツール](#agent-tools)
    - [ツールの承認](#tool-approvals)
    - [スケジュールされたターン](#scheduled-turns)
    - [エージェントへのプロンプト送信](#prompting-agents)
- [ハンドラ](#handlers)
    - [ハンドラの作成](#creating-handlers)
    - [ボットイベント](#bot-events)
    - [プラットフォームアカウントの連携](#linking-platform-accounts)
    - [サブスクリプション](#subscriptions)
    - [バッチされたメッセージ](#batched-messages)
    - [エージェントとハンドラの組み合わせ](#combining-agents-and-handlers)
- [スレッド](#threads)
    - [メッセージの送信](#sending-messages)
    - [編集、削除、リアクション](#editing-deleting-and-reacting)
    - [入力中インジケーター](#typing-indicators)
    - [スレッドメタデータ](#thread-metadata)
    - [メッセージ履歴](#message-history)
    - [チャネルとダイレクトメッセージ](#channels-and-direct-messages)
    - [ケイパビリティ](#capabilities)
- [カード](#cards)
    - [ボタンクリックの処理](#handling-button-clicks)
    - [メニュー](#menus)
    - [リンクボタン](#link-buttons)
    - [プラットフォームの生ペイロード](#raw-platform-payloads)
- [添付ファイル](#attachments)
- [Webチャット](#web-chat)
    - [チャットの描画](#rendering-the-chat)
    - [Webターンの実行](#running-web-turns)
    - [メッセージのペジネーション](#paginating-messages)
    - [新しいスレッドの開始](#starting-new-threads)
    - [ブラウザからのメッセージ送信](#sending-messages-from-the-browser)
    - [ブラウザからのファイル送信](#sending-files-from-the-browser)
    - [ブラウザでのツールの承認](#approving-tools-in-the-browser)
    - [チャットへのリアクション](#reacting-to-the-chat)
    - [エラーの処理](#handling-errors)
    - [Webユーザーの識別](#identifying-web-users)
    - [ゲストの許可](#allowing-guests)
    - [独自のチャットの構築](#building-your-own-chat)
- [カスタムドライバ](#custom-drivers)
- [スレッドのプルーニング](#pruning-threads)
- [テスト](#testing)
    - [Webチャットのテスト](#testing-web-chats)

<a name="introduction"></a>
## イントロダクション

[Laravel Converse](https://github.com/laravel/converse)は、Slack、Telegram、GitHub、Microsoft Teams、およびアプリケーション独自のWebページを介して通信するチャットボットを構築するための統一APIを提供します。ボットは一度だけ記述すればよく、各プラットフォームのWebフック、スレッド、メッセージ形式はConverseが処理します。

たとえば、チームのSlackチャネルで質問に答え、新しいGitHub issueに返信し、アプリケーションのヘルプページで顧客とチャットするサポートボットを構築できます。Converseは[Laravel AI SDK](/docs/{{version}}/ai-sdk)とも連携するため、AIエージェントがボットのメッセージに答え、その一方でConverseが会話メモリ、入力中インジケーター、[ツール](#agent-tools)、[ツールの承認](#tool-approvals)を管理します。

ゼロから新しいエージェントプロジェクトを始める場合は、ConverseとAI SDKがすでに設定済みの状態で同梱されている[Agent Kit](/docs/{{version}}/agent-kit)をご確認ください。

<a name="installation"></a>
## インストール

ConverseにはPHP 8.4以降が必要です。Composerを使用してアプリケーションにインストールしてください：

```shell
composer require laravel/converse
```

次に、`converse:install` Artisanコマンドを実行してください：

```shell
php artisan converse:install
```

このコマンドは、`config/converse.php`、`routes/bot.php`、ConverseおよびAI SDKのマイグレーションを公開します。また、`app/Ai/Agents`に`Assistant`エージェントを生成し、`assistant`ボットとして登録し、データベースマイグレーションの実行を提案します。

インストール中に、コマンドはWebチャットを構築する予定かどうかを尋ねます。「はい」と答えると、`assistant`ボットが`web`コネクションに登録され、VueまたはReactを使用するInertiaアプリケーションでは、[Webチャットガイド](#web-chat)で説明されているチャットページがスカフォールドされます。「いいえ」と答えると、`assistant`はプラットフォームコネクションなしの状態になります（`routes/bot.php`に追加するまで）。このプロンプトは`--without-web`を渡すことでスキップできます。

`Assistant`エージェントはAI SDKのデフォルトプロバイダを使用します。そのため、`OPENAI_API_KEY`などのプロバイダの認証情報を`.env`に追加してください。別のプロバイダを設定するには、[AI SDK設定ガイド](/docs/{{version}}/ai-sdk#configuration)をご確認ください。

Converseをインストールしたら、`php artisan converse:chat assistant`でターミナルから直接`assistant`ボットをテストできます。ターミナルチャットのオプションについて詳しくは、[ターミナルでのチャット](#chatting-from-the-terminal)をご確認ください。

> [!WARNING]
> ConverseはチャットプラットフォームやWebチャットからのメッセージをキューで処理します。そのため、ボットが返信するのは[キューワーカ](/docs/{{version}}/queues#running-the-queue-worker)が実行されている間だけです。

<a name="configuration"></a>
## 設定

Converseは設定を`config/converse.php`に保持します。その`connections`配列は、各ドライバと1つのプラットフォームアカウントの認証情報をペアにし、サポートされているすべてのプラットフォームについて1つのコネクションから始まります：

```php
'connections' => [
    'slack' => [
        'driver' => 'slack',
        'bot_token' => env('SLACK_BOT_TOKEN'),
        'webhook_secret' => env('SLACK_WEBHOOK_SECRET'),
    ],

    'telegram' => [
        'driver' => 'telegram',
        'bot_token' => env('TELEGRAM_BOT_TOKEN'),
        'bot_username' => env('TELEGRAM_BOT_USERNAME'),
        'webhook_secret' => env('TELEGRAM_WEBHOOK_SECRET'),
    ],

    'github' => [
        'driver' => 'github',
        'app_id' => env('GITHUB_APP_ID'),
        'private_key' => env('GITHUB_PRIVATE_KEY'),
        'webhook_secret' => env('GITHUB_WEBHOOK_SECRET'),
    ],

    'teams' => [
        'driver' => 'teams',
        'client_id' => env('TEAMS_CLIENT_ID'),
        'client_secret' => env('TEAMS_CLIENT_SECRET'),
        'tenant_id' => env('TEAMS_TENANT_ID'),
    ],

    'web' => [
        'driver' => 'web',
        // ...
    ],
],
```

各コネクションは1つのアカウントを表すため、同じドライバを使って複数のコネクションを定義できます。たとえば、別々のSlackワークスペース用に2つのSlackコネクションを用意するなどです。`web`コネクションのオプションについて詳しくは、[Webターンの実行](#running-web-turns)をご確認ください。

<a name="webhooks"></a>
### Webフック

各ボットは、そのコネクションのWebフックを次のURLで受け取ります：

```text
{APP_URL}/converse/{bot}/{connection}
```

たとえば、`support`という名前のボットはSlackのWebフックを`/converse/support/slack`で受け取ります。Converseは受信したすべてのWebフックを即座に検証して応答し、その後イベントをキューで処理します。

ボットがWebフックを受け付けるのは、`routes/bot.php`で[そのボットに登録されている](#defining-bots)コネクションに対してのみです。Converseは、登録されていないコネクションに送信されたWebフックに対して（プラットフォームの検証リクエストも含め）`404`ステータスコードを返します。プラットフォームを設定する前に、そのコネクションにボットを登録してください。

<a name="queues"></a>
### キュー

Converseはアプリケーションのデフォルトのキューコネクション名とキュー名を使用します（`CONVERSE_QUEUE_CONNECTION`と`CONVERSE_QUEUE_NAME`で上書きしない限り）：

```ini
CONVERSE_QUEUE_CONNECTION=redis
CONVERSE_QUEUE_NAME=converse
```

ボットのメッセージに答えるキュー投入済みジョブは、デフォルトでは60秒後にタイムアウトします。エージェントが複数の遅いツールを呼び出す場合は、`CONVERSE_TURN_TIMEOUT`で上限を引き上げてください。その際、キューコネクションの[`retry_after`](/docs/{{version}}/queues#job-expiration)値をタイムアウトより大きくしてください：

```ini
CONVERSE_TURN_TIMEOUT=180
```

このタイムアウトはWebチャットのターンにも適用されます。[Webターンの実行](#running-web-turns)で説明しています。

<a name="rate-limits"></a>
### レート制限

Slack、Telegram、GitHub、Microsoft TeamsがAPIリクエストにレート制限をかけた場合、Converseは再試行する前にプラットフォームが求める期間だけ待機します。デフォルトで最大5秒までの短い待機については、Converseはジョブを一時停止し、その場でリクエストを再試行します。そのしきい値は、`config/converse.php`の`turns`配列に`rate_limit_wait`を追加することで調整できます：

```php
'turns' => [
    // ...
    'rate_limit_wait' => 10,
],
```

より長い待機については、Converseはジョブを[キュー](#queues)に解放して戻し、待機時間が過ぎたら再実行します。レート制限を受けたアクション、リアクション、コマンドも同様にキューに解放します。各ジョブはデフォルトで最大3回まで試行され、`turns`配列の`max_attempts`で変更できます。試行回数が尽きると、Converseは失敗メッセージを送らずにターンを破棄します。`sync`、`deferred`、`background`キュードライバはジョブを遅延できないため、これらのドライバ上のレート制限を受けたジョブは即座に失敗し、そのメッセージは次のメッセージが届いたときにConverseが再処理します。

再試行されるハンドラは最初から実行されるため、レート制限を受ける前に送信したメッセージは再送信されます。エージェントボットについては、Converseは完了した返信をキャッシュし、エージェントに再プロンプトすることなく次の試行で送信します（ただし、その間に新しいメッセージが届いた場合はこの限りではありません）。

ターン以外の場所、たとえば独自のキュー投入済みジョブの中でレート制限を受けたリクエストは`RateLimitedException`を投げます。`retryAfter`メソッドを呼び出すことで、待機する秒数を取得できます：

```php
use Laravel\Converse\Exceptions\RateLimitedException;

try {
    $thread->send('Your deployment finished.');
} catch (RateLimitedException $exception) {
    $this->release($exception->retryAfter());
}
```

<a name="database-and-cache"></a>
### データベース、キャッシュ、ストレージ

Converseはスレッドとメッセージをアプリケーションのデフォルトデータベースコネクションに保存し、ボットがスレッドに答えている間そのスレッドをロックするためにデフォルトキャッシュストアを使用します。キャッシュストアは[アトミックロック](/docs/{{version}}/cache#atomic-locks)をサポートしなければならず、複数のサーバにまたがってキューワーカを実行する場合は、すべてのワーカが同じキャッシュストアを共有しなければなりません。別のデータベースコネクションやキャッシュストアを選ぶ場合は、`CONVERSE_DB_CONNECTION`と`CONVERSE_CACHE_STORE`を設定してください：

```ini
CONVERSE_DB_CONNECTION=pgsql
CONVERSE_CACHE_STORE=redis
```

Converseは[ユーザーが送信したファイル](#attachments)をアプリケーションのデフォルトファイルシステムディスクに保存します。キューワーカがメッセージ処理中に各ファイルを保存し、Webサーバが後でそれをブラウザに提供する可能性があるため、両プロセスは同じディスクに到達できなければなりません。キューワーカがWebサーバとは別のサーバで実行される場合（[Laravel Cloud](https://cloud.laravel.com)のような環境）は、添付ファイルをS3バケットなどのオブジェクトストレージに保存してください。

<a name="platforms"></a>
## プラットフォーム

ConverseにはSlack、Telegram、GitHub、Microsoft Teams用のドライバが同梱されています。各プラットフォームにはそれぞれの認証情報が必要で、Webフックは（[Laravel Cloud](https://cloud.laravel.com)のドメインや、[Laravel Herd](https://herd.laravel.com)、[Expose](https://expose.dev)、[Ngrok](https://ngrok.com/)からのトンネルなど）公開HTTPS URLに送信されます。

`converse:setup` Artisanコマンドを実行すると、プラットフォームに接続し、その認証情報をローカルの`.env`ファイルに書き込むことができます。WebフックURLがデプロイ済み環境を指す場合は、それらの変数を本番環境にもコピーしてください。URLが変わるたびに`converse:setup`を再実行でき、複数のボットがコネクションを共有する場合は`--bot`を渡せます。

<a name="slack"></a>
### Slack

Slackボットを接続する最も速い方法は`converse:setup`です。まず[ボットを`slack`コネクションに登録](#webhooks)しておき、次に実行してください：

```shell
php artisan converse:setup slack
```

このコマンドは、[api.slack.com/apps](https://api.slack.com/apps)の**Your App Configuration Tokens**で生成できるアプリ設定トークンを使ってSlack Appを作成します。Converseはそのトークンを保存しません。アプリをインストールしてボットトークンを貼り付けると、コマンドは`SLACK_BOT_TOKEN`と`SLACK_WEBHOOK_SECRET`を`.env`に書き込み、アプリの送信先をWebフックURLに設定します。Slackはこれを直ちに検証します。

<a name="configuring-slack-manually"></a>
#### Slackを手作業で設定する

Slack Appを自作する場合は、アプリケーションが公開HTTPS URLから到達可能で、ボットがまず[`slack`コネクションに登録](#webhooks)されていることを確認してください。Slackはアプリ作成直後に検証リクエストを送信するためです。ローカル開発中は、[Cloudflare Tunnel](https://developers.cloudflare.com/tunnel/)、[Expose](https://expose.dev)、[Ngrok](https://ngrok.com/)などのトンネルでアプリケーションを公開してください。

[api.slack.com/apps](https://api.slack.com/apps)を開き、**Create New App**をクリックし、**From a manifest**を選んでワークスペースを選択してください。以下のマニフェストを貼り付け、`support`をボット名に、各URLをボットの[WebフックURL](#webhooks)に置き換えてください：

```json
{
    "display_information": {
        "name": "support"
    },
    "features": {
        "app_home": {
            "home_tab_enabled": false,
            "messages_tab_enabled": true,
            "messages_tab_read_only_enabled": false
        },
        "bot_user": {
            "display_name": "support",
            "always_online": true
        },
        "agent_view": {
            "agent_description": "Answers questions from the support team."
        },
        "slash_commands": [
            {
                "command": "/support",
                "url": "https://example.com/converse/support/slack",
                "description": "Talk to the support bot",
                "should_escape": false
            }
        ]
    },
    "oauth_config": {
        "scopes": {
            "bot": [
                "app_mentions:read",
                "assistant:write",
                "channels:history",
                "channels:read",
                "chat:write",
                "chat:write.public",
                "commands",
                "files:read",
                "files:write",
                "groups:history",
                "groups:read",
                "im:history",
                "im:read",
                "im:write",
                "mpim:history",
                "mpim:read",
                "reactions:read",
                "reactions:write",
                "users:read"
            ]
        },
        "pkce_enabled": false
    },
    "settings": {
        "event_subscriptions": {
            "request_url": "https://example.com/converse/support/slack",
            "bot_events": [
                "app_mention",
                "message.channels",
                "message.groups",
                "message.im",
                "message.mpim",
                "reaction_added",
                "reaction_removed"
            ]
        },
        "interactivity": {
            "is_enabled": true,
            "request_url": "https://example.com/converse/support/slack"
        },
        "org_deploy_enabled": false,
        "socket_mode_enabled": false,
        "token_rotation_enabled": false,
        "is_mcp_enabled": false
    }
}
```

Slack Appを作成すると、リクエストURLがまだ検証されていない旨の警告がSlackから表示されます。これは想定どおりです。Converseは、署名シークレットを設定するまでSlackの検証リクエストを拒否するためです。

ワークスペースにSlack Appをインストールし、**Install App**から「Bot User OAuth Token」を、**Basic Information**から「Signing Secret」をコピーして環境変数に入力してください：

```ini
SLACK_BOT_TOKEN=xoxb-your-bot-token
SLACK_WEBHOOK_SECRET=your-signing-secret
```

アプリケーションを再デプロイし、**App Manifest**ページの警告にある**Click here to verify**をクリックしてください。Slackが検証チャレンジを再送信し、Converseがエンドポイントを確認します。

次に、ボットが読むべきすべてのチャネルに、各チャネルで`/invite @support`を送信してボットを招待してください。ダイレクトメッセージは招待なしで届きます。スコープを変更するたびにワークスペースにSlack Appを再インストールしてください。

ボットがマニフェストの`/support`スラッシュコマンドに答えるのは、その[ハンドラ](#creating-handlers)が`HandlesCommands`を実装している場合のみです。エージェントボットはスラッシュコマンドに単独では答えないためです。スラッシュコマンドが必要ない場合は、マニフェストから`slash_commands`ブロックを削除してください。

<a name="telegram"></a>
### Telegram

Telegramボットを接続する最も速い方法は`converse:setup`です。まず[ボットを`telegram`コネクションに登録](#webhooks)しておき、次に実行してください：

```shell
php artisan converse:setup telegram
```

このコマンドは[@BotFather](https://t.me/botfather)でのボット作成を案内し、`TELEGRAM_BOT_TOKEN`、`TELEGRAM_BOT_USERNAME`、`TELEGRAM_WEBHOOK_SECRET`を`.env`に書き込み、ボットのWebフックURLをTelegramに登録します。

<a name="configuring-telegram-manually"></a>
#### Telegramを手作業で設定する

ボットを自分で設定する場合は、[@BotFather](https://t.me/botfather)に`/newbot`を送信してください。ボットのトークン、`@`を除いたユーザー名、ランダムなWebフックシークレットを`.env`に追加してください。Telegramではシークレットに文字、数字、アンダースコア、ハイフンを使用できます：

```ini
TELEGRAM_BOT_TOKEN=123456789:your-bot-token
TELEGRAM_BOT_USERNAME=support_bot
TELEGRAM_WEBHOOK_SECRET=your-random-secret
```

次に、ボットトークン、WebフックURL、シークレットを置き換えて、ボットのWebフックURLとシークレットをTelegramに登録してください：

```shell
curl -X POST "https://api.telegram.org/bot<your-bot-token>/setWebhook" \
    -d "url=https://example.com/converse/support/telegram" \
    -d "secret_token=<your-webhook-secret>" \
    -d "allowed_updates=[\"message\",\"edited_message\",\"channel_post\",\"edited_channel_post\",\"callback_query\",\"message_reaction\"]"
```

デフォルトでは、Telegramのプライバシーモードによりボットは自分宛てのグループメッセージ（コマンドやボットへの返信など）に限定されます。グループ内のすべてのメッセージを受け取るには、BotFatherに`/setprivacy`を送信し、「Disable」を選択した後、ボットを各グループから削除して再度追加してください。Telegramはリアクションイベントもグループ管理者であるボットにのみ配信します。

Telegramでは各チャットがチャネルです。トピックが有効なグループでは、各トピックが独立したスレッドになります。そうでない場合はチャット全体が1つのスレッドです。

<a name="github"></a>
### GitHub

GitHubでは、リポジトリがチャネル、各issueまたはpull requestがスレッド、各コメントがメッセージになります。ボットはGitHub Appとしてコメントを投稿します。

GitHubボットを接続する最も速い方法は`converse:setup`です。まず[ボットを`github`コネクションに登録](#webhooks)しておき、次に実行してください：

```shell
php artisan converse:setup github
```

このコマンドは、ボットに必要な権限、イベント、WebフックURLが事前入力されたGitHubページを開きます。GitHubで確認すると、コマンドは`GITHUB_APP_ID`、`GITHUB_PRIVATE_KEY`、`GITHUB_WEBHOOK_SECRET`、`GITHUB_CLIENT_ID`、`GITHUB_CLIENT_SECRET`を`.env`に書き込み、アプリをインストールするためのリンクを表示します。

<a name="configuring-github-manually"></a>
#### GitHubを手作業で設定する

GitHub Appを自作する場合は、ユーザーまたは組織の**Settings > Developer settings > GitHub Apps**を開き、**New GitHub App**をクリックして、次の設定を行ってください：

<div class="content-list" markdown="1">

- **Webhook URL**：ボットの[WebフックURL](#webhooks)（例：`https://example.com/converse/support/github`）。
- **Webhook secret**：Converseが各Webフックを検証するために使用するランダムな文字列。
- **Repository permissions**：**Issues**と**Pull requests**は「Read and write」、**Metadata**は「Read-only」。
- **Subscribe to events**：**Issues**、**Issue comment**、**Pull request**、**Pull request review comment**。
- **Where can this GitHub App be installed?**：自分のアカウント以外にも提供する場合は「Any account」。

</div>

アプリを作成したら、その「App ID」をコピーし、**Generate a private key**をクリックしてください。ボットが対象とするリポジトリにアプリをインストールし、App ID、秘密鍵、Webフックシークレットを`.env`に追加してください。キーは複数行にわたせるよう、二重引用符で囲むか、キーファイルを指す`file://` URLを渡してください：

```ini
GITHUB_APP_ID=123456
GITHUB_WEBHOOK_SECRET=your-random-secret
GITHUB_PRIVATE_KEY="-----BEGIN RSA PRIVATE KEY-----
MIIEpAIBAAKCAQEA...
-----END RSA PRIVATE KEY-----"

# Or...
GITHUB_PRIVATE_KEY=file:///path/to/your-app.private-key.pem
```

GitHub Enterprise Serverでホストされているリポジトリについては、`config/converse.php`の`github`コネクションに、インスタンスのAPI URLを持つ`base_url`オプションを追加してください：

```php
'github' => [
    'driver' => 'github',
    // ...
    'base_url' => 'https://github.example.com/api/v3',
],
```

<a name="github-platform-differences"></a>
#### GitHubプラットフォームの違い

issueまたはpull requestの本体が、そのスレッドの最初のメッセージです。pull requestの**Files changed**タブへのコメントは別々のスレッドを形成するため、ボットの返信は答えたレビューコメントの下に表示されます。Converseは`@{slug}`と`@{slug}[bot]`の両方をメンションとして扱います（`{slug}`はGitHub Appのスラッグです）。

GitHubはコメントをGitHub Flavored Markdownとして描画します。Converseはプレーンな文字列をリテラルテキストとして投稿するため、Markdown文字はエスケープされ、`@`ハンドルは誰にも通知しません。コメントをフォーマットしたりユーザーをメンションしたりするには、[`Markdown`インスタンス](#sending-messages)を送信してください。Converseは[カード](#cards)もMarkdownとして描画し、リンクボタンをリンクに、その他のコントロールを太字ラベルに変換します。

GitHubはインタラクティブボタンをサポートしていないため、[ツールの承認](#tool-approvals)リクエストではユーザーに`approve`や`reject`などの単語で返信するよう求めます。返信でボットをメンションしてもよく、たとえば`@support approve`のようにします。

GitHubでは、イベントの[user](#bot-events) `id`メソッドは作成者のGitHubログイン（`taylorotwell`など）を返します。

ボットはGitHubがサポートする8種類のリアクションを追加・削除でき、これらは`Emoji`列挙型のケース`ThumbsUp`、`ThumbsDown`、`Laugh`、`Thinking`、`Heart`、`Party`、`Rocket`、`Eyes`に対応します。GitHubはリアクションイベントをボットに配信しません。また、ボットはissueまたはpull requestの本体を編集できますが、削除はできません。GitHubが他にサポートする機能を確認するには、[ケイパビリティ](#capabilities)テーブルをご確認ください。

<a name="microsoft-teams"></a>
### Microsoft Teams

Microsoft Teamsでは、ボットとの個人チャットはダイレクトメッセージであり、グループチャットは単一スレッドのチャネルです。Teamsチャネルでは各投稿とその返信がスレッドを形成するため、ボットはメンションされた返信チェーンで答えます。

Teamsボットを接続する最も速い方法は`converse:setup`です。まず[ボットを`teams`コネクションに登録](#webhooks)しておき、次に実行してください：

```shell
php artisan converse:setup teams
```

カスタムTeamsアプリをアップロードできるMicrosoft 365アカウントが必要です。このコマンドはボットのメッセージングエンドポイントを設定できないため、WebフックURLを表示し、[Teams Developer Portal](https://dev.teams.microsoft.com/bots)でのボット作成を案内します。ボットID、クライアントシークレット、テナントIDを貼り付けると、コマンドはMicrosoft Entraでそれらを確認し、`TEAMS_CLIENT_ID`、`TEAMS_CLIENT_SECRET`、`TEAMS_TENANT_ID`を`.env`に書き込みます。

<a name="configuring-microsoft-teams-manually"></a>
#### Microsoft Teamsを手作業で設定する

ボットを自分で設定する場合は、[Teams Developer Portal](https://dev.teams.microsoft.com/bots)の**Tools > Bot management**を開いて新しいボットを作成してください。**Configure**で**HTTPS endpoint**を選択し、ボットの[WebフックURL](#webhooks)（例：`https://example.com/converse/support/teams`）を入力してください。**Client secrets**でシークレットを追加し、その値をコピーしてください。その後、ボットID、シークレット、Microsoft EntraテナントIDを`.env`に追加してください：

```ini
TEAMS_CLIENT_ID=00000000-0000-0000-0000-000000000000
TEAMS_CLIENT_SECRET=your-client-secret
TEAMS_TENANT_ID=00000000-0000-0000-0000-000000000000
```

ボットにメッセージを送るには、Developer Portalの**Apps > App features > Bot**でTeamsアプリに追加し、**Preview in Teams**を選択してください。

> [!WARNING]
> `TEAMS_TENANT_ID`が空の場合、ボットはマルチテナントとなり、インストールした任意のMicrosoft 365組織からのメッセージを受け付けます。テナントIDを設定して、ボットを自組織に限定してください。

<a name="microsoft-teams-platform-differences"></a>
#### Microsoft Teamsプラットフォームの違い

デフォルトでは、Teamsはボットをメンションするチャネルメッセージとグループチャットメッセージのみをボットに送信します。Converseはメッセージ本文からボット自身のメンションを取り除き、他のユーザーへのメンションを`@Name`に変換します。

Teamsでは、イベントの[user](#bot-events) `id`メソッドはユーザーのMicrosoft EntraオブジェクトIDを返し、Teamsがそれを送信しない場合はTeamsユーザーIDを返します。Converseはプレーンな文字列をプレーンテキストとして投稿します。メッセージをフォーマットしたりユーザーをメンションしたりするには、[`Markdown`インスタンス](#sending-messages)を送信してください。

Converseは[カード](#cards)をAdaptive Cardsとして描画するため、ボタン、メニュー、[ツールの承認](#tool-approvals)はSlackと同様に機能します。Teamsボットはリアクションを追加したり一時メッセージを送信したりできません。また、ConverseはTeamsでユーザーが送信したファイルをダウンロードしません。Teamsが他にサポートする機能を確認するには、[ケイパビリティ](#capabilities)テーブルをご確認ください。

<a name="github-installation-tokens"></a>
#### GitHubインストールアクセストークン

GitHubのMCPサーバなど、別のGitHubクライアントがボットとして動作すべき場合があります。GitHub Appトークンに自分で署名する代わりに、GitHubドライバに`installationToken`メソッドでインストールアクセストークンを求めることができます。`Converse::connection`は任意のドライバを返す可能性があるため、呼び出す前に`GithubDriver`を確認してください：

```php
use Laravel\Converse\Drivers\Github\GithubDriver;
use Laravel\Converse\Facades\Converse;

$github = Converse::connection('github');

if ($github instanceof GithubDriver) {
    $token = $github->installationToken('laravel/converse');
}
```

デフォルトでは、このトークンは指定したリポジトリにのみ到達できるため、エージェントのツールに渡しても安全です。クライアントがGitHub Appのインストールが対象とするすべてのリポジトリを必要とする場合は、`scoped`引数を`false`に設定してください。Converseはその後、自身のGitHubリクエストに使用するのと同じトークンを返します：

```php
$token = $github->installationToken('laravel/converse', scoped: false);
```

GitHubインストールアクセストークンは1時間で期限切れになります。Converseは各トークンをキャッシュし、期限切れ前に置き換えます。そのため、値を自分で保存するのではなく、トークンが必要になるたびに`installationToken`を呼び出すべきです。

<a name="defining-bots"></a>
## ボットの定義

ボットは`Converse`ファサードを使って`routes/bot.php`に登録します。`converse:install`を実行すると、すでに`assistant`ボットがそこに登録されています：

```php
use App\Ai\Agents\Assistant;
use Laravel\Converse\Facades\Converse;

Converse::agent('assistant', Assistant::class)
    ->connections([
        'web',
        // 'slack',
        // 'telegram',
    ]);
```

すべてのボットには名前、1つ以上の[コネクション](#configuration)、そして受信メッセージに答えるAIエージェントまたはハンドラがあります：

<div class="content-list" markdown="1">

- **エージェントボット**は[AIエージェント](#ai-agents)でメッセージに答え、`Converse::agent`で登録します。サポートの質問に答えるような、オープンエンドな会話にはエージェントボットを選んでください。
- **ハンドラボット**は自分で書くPHP[ハンドラ](#handlers)クラスでメッセージに答え、`Converse::bot`で登録します。誰かが`/deploy`と入力したときにデプロイを実行するような、予測可能なコマンドやワークフローにはハンドラボットを選んでください。

</div>

エージェントボットは、スラッシュコマンドなどの特定イベントのためにハンドラとペアにすることもできます。両者の連携方法については、[エージェントとハンドラの組み合わせ](#combining-agents-and-handlers)をご確認ください。

`php artisan make:bot SupportAgent --agent`でエージェントを生成するか、`php artisan make:bot DeployBot`でハンドラを生成してください。各クラスのカスタマイズ方法については、[エージェントボット](#agent-bots)と[ハンドラの作成](#creating-handlers)をご確認ください。`routes/bot.php`では、1つ以上のコネクション名に`connection`を、配列には`connections`を使って登録してください：

```php
use App\Ai\Agents\SupportAgent;
use App\Bots\DeployBot;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', SupportAgent::class)
    ->connection('slack', 'telegram');

Converse::bot('deploy', DeployBot::class)
    ->connection('slack');
```

ボットがスレッド内の新しいメッセージに答える1回を「ターン」と呼びます。Converseは1スレッドにつき同時に最大1ターンだけ実行します。

登録されているすべてのボットとそのコネクションを確認するには、`converse:list` Artisanコマンドを実行してください：

```shell
php artisan converse:list
```

<a name="chatting-from-the-terminal"></a>
### ターミナルでのチャット

ボットを構築中は、`converse:chat`を使ってターミナルでローカルにチャットできます：

```shell
php artisan converse:chat support
```

アプリケーションのユーザーの1人としてチャットするには、ユーザーのIDを`--user`に渡してください。Converseはボットの`web`コネクションに設定されたガード（またはアプリケーションのデフォルトガード）でユーザーをロードし、[ユーザーリゾルバ](#identifying-web-users)を定義している場合はそれを通して実行します。各ボットイベントの`user`メソッドはそのユーザーを返し、エージェントボットはそれを[`$participant`](#agent-bots)として受け取ります（`web`コネクションと同様です）：

```shell
php artisan converse:chat support --user=1
```

ターミナルチャットはシェルで同期的に実行されるため、チャットプラットフォーム、デプロイ、キューワーカは必要ありません。エージェントボットについては、エージェントが行う各ツール呼び出しも表示します。

入力した各行はダイレクトメッセージとして届きます。ハンドラが`HandlesDirectMessages`も`HandlesMessages`も実装せずに`HandlesMentions`を実装している場合、Converseはターミナルメッセージを`handleMention`に配信します。そのため、`make:bot`で生成されたハンドラがそのまま使えます。

`/`で始まる行はスラッシュコマンドとして届きます（組み込みのターミナルチャットコマンドを除く。これらは`/help`と入力して一覧できます）。`exit`と入力するかEscapeを押すとチャットを終了します。コマンドはスレッドのIDを表示するため、後で`--thread`で会話を再開できます。ユーザーとの会話を再開する場合は、開始時と同じ`--user` IDを渡してください。

アプリケーションにボットが1つだけ定義されている場合は、ボット名を省略できます。第2引数にメッセージを渡すことで、単一のプロンプトを送信して返信を表示し終了することもできます：

```shell
php artisan converse:chat support "Where is my order?"
```

<a name="debouncing-messages"></a>
### メッセージのデバウンス

人は1段落の代わりに短いメッセージを連続して送ることがよくあります。`debounce`を呼び出して、メッセージが届いてから数秒待ってからターンを開始することで、Converseが後続メッセージを同じターンにまとめます：

```php
use App\Ai\Agents\SupportAgent;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', SupportAgent::class)
    ->connection('slack')
    ->debounce(3);
```

すべてのボットにデフォルトのデバウンス遅延を適用するには、`.env`に`CONVERSE_TURN_DEBOUNCE`を設定してください。

<a name="middleware"></a>
### ミドルウェア

ミドルウェアを使用すると、ボットが処理する前に受信ボットイベントを検査、変換、または破棄できます。`make:bot-middleware`で`app/Bots/Middleware`にミドルウェアクラスを生成してください：

```shell
php artisan make:bot-middleware EnsureUserIsEmployee
```

`$next($event)`を呼び出すとイベントをボットに渡し、`null`を返すと破棄します：

```php
<?php

namespace App\Bots\Middleware;

use Closure;
use Laravel\Converse\Contracts\BotEvent;

class EnsureUserIsEmployee
{
    /**
     * Handle an incoming bot event.
     */
    public function handle(BotEvent $event, Closure $next): mixed
    {
        if (! in_array($event->user()->id(), config('services.slack.employees', []))) {
            return null;
        }

        return $next($event);
    }
}
```

`routes/bot.php`で`middleware`を使ってボットにミドルウェアを付与してください。クラス名、クロージャ、ミドルウェアインスタンスを受け付けます：

```php
use App\Ai\Agents\SupportAgent;
use App\Bots\Middleware\EnsureUserIsEmployee;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', SupportAgent::class)
    ->connection('slack')
    ->middleware(EnsureUserIsEmployee::class);
```

たとえば、ボットをダイレクトメッセージに限定するには、他のすべてのイベントを破棄するクロージャを渡してください：

```php
use App\Ai\Agents\SupportAgent;
use Closure;
use Laravel\Converse\Contracts\BotEvent;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', SupportAgent::class)
    ->connection('slack')
    ->middleware(function (BotEvent $event, Closure $next) {
        return $event->isDirectMessage() ? $next($event) : null;
    });
```

Converseがターン中のメッセージをバッチして次のターンに[まとめる](#batched-messages)と、ミドルウェアはバッチ内の各メッセージに対して1回実行されます。ミドルウェアが破棄したメッセージはターンから除外され、通過した最新のメッセージがターンを駆動します。

ミドルウェアは[スケジュールされた](#scheduled-turns)ターンや[プロンプト送信](#prompting-agents)されたターンでも実行されます（ユーザーは匿名です）。そのため、上記の`EnsureUserIsEmployee`はそれらを破棄します。そのようなターンを通す場合は、`$event->isScheduled()`を確認してください。

<a name="ai-agents"></a>
## AIエージェント

[Laravel AI SDK](/docs/{{version}}/ai-sdk)で構築された任意のエージェントが、ボットのメッセージに答えることができます。ConverseはAI SDKを依存関係としてインストールし、`converse:install`はエージェントが会話履歴を保存するために必要なマイグレーションを公開します。

<a name="agent-bots"></a>
### エージェントボット

ボットのメッセージに答えるエージェントは、AI SDKの[`RemembersConversations`](/docs/{{version}}/ai-sdk#remembering-conversations)トレイトを使用し、各スレッドからの以前のメッセージを会話履歴に保持すべきです。`make:bot`を`--agent`付きで実行すると、そのトレイトがすでに適用されたエージェントが生成されます。また、AI SDKの`make:agent`コマンドで生成し、トレイトを自分で追加することもできます：

```shell
php artisan make:bot SupportAgent --agent
```

`Converse::agent`で登録すると、エージェントはメンション、ダイレクトメッセージ、サブスクライブ中のスレッドのメッセージに答え、Converseは作業中に入力中インジケーターを表示します。ハンドラボットとは異なり、エージェントボットは進行中のターンの終了を待ちません。ターン中に新しいメッセージが届くと、Converseは現在のターンを停止し、待機中のすべてのメッセージで新しいターンを開始します。ターンを停止しても、ツールがすでに実行した作業は取り消されません。

Slack、Telegram、および`converse:chat`では、エージェントボットはスラッシュコマンドに答えません。スラッシュコマンドを処理するには、`HandlesCommands`を実装するハンドラと[エージェントをペア](#combining-agents-and-handlers)にしてください。`web`コネクションでは、`/`で始まるメッセージはボットのハンドラが`HandlesCommands`を実装している場合にのみスラッシュコマンドとして扱われます。そうでない場合は通常のメッセージとしてエージェントに届きます。

デフォルトでは、エージェントボットはメンションされたすべてのスレッドをサブスクライブします。そのため、後続の返信には別のメンションは必要ありません。すべてのメッセージにメンションを必須とする場合は、`routes/bot.php`で`unsubscribeFromMentions`を呼び出してください：

```php
use App\Ai\Agents\SupportAgent;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', SupportAgent::class)
    ->connection('slack')
    ->unsubscribeFromMentions();
```

実行時にどのエージェントがターンを処理するかを選ぶ必要がある場合は、`Converse::agent`にクロージャを渡してください。Converseは現在の`Thread`をクロージャに渡します：

```php
use App\Ai\Agents\ConciergeAgent;
use App\Ai\Agents\SupportAgent;
use Laravel\Converse\Facades\Converse;
use Laravel\Converse\Thread;

Converse::agent('support', fn (Thread $thread) => $thread->isDirectMessage()
    ? new ConciergeAgent
    : new SupportAgent
)->connection('slack');
```

クロージャは`$message`パラメータを宣言して最新の`BotEvent`を受け取ることもできます（送信者をエージェントに渡すなど）。スケジュールされたターンや[プロンプト送信](#prompting-agents)されたターンでは、そのユーザーは匿名です：

```php
use App\Ai\Agents\SupportAgent;
use Laravel\Converse\Contracts\BotEvent;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', fn (BotEvent $message) => new SupportAgent($message->user()))
    ->connection('slack');
```

[`web`コネクション](#web-chat)では、または`--user`付きで[ターミナルでのチャット](#chatting-from-the-terminal)を行う場合、クロージャは`$participant`パラメータを宣言してチャットの所有者を受け取ることもできます。通常これはアプリケーションの認証済みユーザーであり、そのユーザー自身のレコードにクエリを限定するため、エージェントとそのツールに渡せます：

```php
use App\Ai\Agents\Assistant;
use App\Models\User;
use Laravel\Converse\Facades\Converse;

Converse::agent('assistant', fn (?User $participant) => new Assistant($participant))
    ->connection('web');
```

> [!WARNING]
> Webターンはキュー上で実行され、ユーザーは認証されていないため、エージェントとそのツール内では`auth()->user()`が`null`を返します。代わりに`$participant`をエージェントに渡してください。`$participant`は[ゲスト](#allowing-guests)については`null`であり、ターミナルで`--user`付きチャットをしない限り、他のコネクションでもnullです。

<a name="agent-tools"></a>
### エージェントツール

Converseは、現在のスレッドとやり取りするための組み込みツールをすべてのエージェントボットに提供します。これらのツールにより、エージェントはスレッド履歴の読み取り、ユーザーやチャネルの検索、添付ファイルのダウンロード、リアクションの追加・削除、スレッドサブスクリプションの管理ができます。ツールはケイパビリティごとにグループ化されています：

<div class="overflow-auto">

| グループ | ツール | デフォルトで有効 |
| --- | --- | --- |
| `threadContext` | `ListMessages`、`ListUsers`、`GetUser`、`GetChannel`、`DownloadAttachment` | はい |
| `reactions` | `AddReaction`、`RemoveReaction` | はい |
| `subscriptions` | `Subscribe`、`Unsubscribe` | はい |
| `messaging` | `SendMessage`、`EditMessage`、`DeleteMessage`、`UpdateStatus` | いいえ |
| `cards` | `SendCard`、`EditCard` | いいえ |

</div>

Converseは現在のスレッドでサポートされているツールのみを登録します。たとえば、リアクションツールはプラットフォームが[リアクション](#capabilities)をサポートする場合にのみ登録され、`ListUsers`、`GetChannel`、`Subscribe`、`Unsubscribe`はダイレクトメッセージでは登録されません。Webチャットは単一ユーザーでチャネルがないため、`web`コネクションのエージェントはデフォルトツールを一切受け取りません。

エージェントボットについて特定のデフォルトツールを無効にするには、`routes/bot.php`で`withoutTools`を呼び出してください：

```php
use App\Ai\Agents\SupportAgent;
use Laravel\Converse\Ai\Tools\Subscribe;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', SupportAgent::class)
    ->connection('slack')
    ->withoutTools([Subscribe::class]);
```

`messaging`と`cards`グループはデフォルトで無効です。有効にするには、エージェントの`tools`メソッドから`Converse::tools()`を使ってそれらを返してください：

```php
use Laravel\Converse\Facades\Converse;

/**
 * Get the tools available to the agent.
 *
 * @return Tool[]
 */
public function tools(): iterable
{
    return [
        ...Converse::tools()->messaging(),
        ...Converse::tools()->cards(),
    ];
}
```

`cards`ツールにより、エージェントはボタン付きのインタラクティブな[カード](#cards)を送信できます。そのボタンの1つをクリックすると、エージェントの新しいターンが始まります。代わりにPHPコードでボタンクリックを処理するには、[エージェントをペア](#combining-agents-and-handlers)にし、[`HandlesActions`](#handling-button-clicks)を実装するハンドラで処理してください。ツールの承認ボタンは引き続きConverseが自動で処理します。

Slackでは、エージェントの`tools`メソッドから`SendEphemeralMessage`も返すことで、ターンを開始したユーザーにのみ表示される返信を送信できます。グループ化されたツールとは異なり、`SendEphemeralMessage`はデフォルトで[承認が必要](#tool-approvals)です。確認なしで一時メッセージを送信させる場合は、`withoutApproval`を呼び出してください：

```php
use Laravel\Converse\Ai\Tools\Slack\SendEphemeralMessage;

/**
 * Get the tools available to the agent.
 *
 * @return Tool[]
 */
public function tools(): iterable
{
    return [
        (new SendEphemeralMessage)->withoutApproval(),
    ];
}
```

独自の[AI SDKツール](/docs/{{version}}/ai-sdk#tools)はConverseのツールと並行して実行されます。スレッドに基づいてカスタムツールを条件付きで登録するには、ツールに`shouldRegister`メソッドを追加してください。Converseは現在の`Thread`を渡し、型ヒントされた他の依存関係を[サービスコンテナ](/docs/{{version}}/container)から注入し、メソッドが`true`を返す場合のみツールを登録します：

```php
use Laravel\Converse\Enums\Capability;
use Laravel\Converse\Thread;

/**
 * Determine if the tool should be registered for the given thread.
 */
public function shouldRegister(Thread $thread): bool
{
    return $thread->supports(Capability::EditMessage);
}
```

Converseは、ボットがスレッドに答えている場合にのみ`shouldRegister`を呼び出します。`(new SupportAgent)->prompt('...')`のようにエージェントに直接プロンプトを送る場合は、カスタムツールは常に登録されます。一方、`Converse::tools()`が返すグループは、アクティブなスレッドが必要なため空になります。

<a name="using-the-current-thread-in-tools"></a>
#### ツールでの現在のスレッドの使用

カスタムツールも、カード送信などのように現在のスレッドに対して動作できます。[サービスコンテナ](/docs/{{version}}/container)から`Laravel\Converse\ThreadContext`を解決し、その`thread`メソッドを呼び出してください。ボット外でエージェントに直接プロンプトを送る場合は`null`を返します：

```php
use App\Models\Order;
use Laravel\Ai\Tools\Request;
use Laravel\Converse\Cards\Card;
use Laravel\Converse\Cards\Text;
use Laravel\Converse\ThreadContext;
use Stringable;

/**
 * Execute the tool.
 */
public function handle(Request $request): Stringable|string
{
    $thread = app(ThreadContext::class)->thread();

    if ($thread === null) {
        return 'This tool may only be used in a chat.';
    }

    $order = Order::findOrFail($request['order_id']);

    $thread->send(
        Card::make("Order #{$order->id}")
            ->withChildren(Text::make("**Total:** {$order->total}"))
            ->withFallback("Order #{$order->id}"),
    );

    return 'The order card was sent.';
}
```

<a name="tool-approvals"></a>
### ツールの承認

エージェントボットが[承認を要するツール](/docs/{{version}}/ai-sdk#human-tool-approval)を呼び出すたびに、Converseはターンを一時停止し、**Approve**ボタンと**Reject**ボタンを備えたカードを送信します。ユーザーが回答すると、Converseはターンを再開します。承認を要する独自のツールも、追加の設定なしで自動的に機能します。

> [!NOTE]
> ツールの承認には、`RemembersConversations`トレイトを使用するエージェントが必要です。

Converseの組み込みツールグループはデフォルトで承認を必要としません。特定のツールに承認を必須とするには、そのクラス名をツールグループの`requireApproval`に渡してください：

```php
use Laravel\Converse\Ai\Tools\SendMessage;
use Laravel\Converse\Facades\Converse;

/**
 * Get the tools available to the agent.
 *
 * @return Tool[]
 */
public function tools(): iterable
{
    return [
        ...Converse::tools()->messaging()->requireApproval(SendMessage::class),
    ];
}
```

引数なしで`requireApproval`を呼び出すと、そのグループ内の承認に対応するすべてのツールに承認が必要になります。`threadContext`ツールと`UpdateStatus`は承認を必要としません。

承認リクエストに答えられるのは、ターンを開始したメッセージのユーザーだけです。[スケジュールされた](#scheduled-turns)ターンや[プロンプト送信](#prompting-agents)されたターンのように、ユーザーがターンを開始していない場合は、スレッド内の誰でも答えられます。

ユーザーはボタンをクリックするか、`yes`、`approve`、`no`、`reject`などの単一単語で返信することで答えられます。ボタンがないプラットフォーム（[GitHub](#github-platform-differences)など）では、テキストでの返信が唯一の方法です。

承認カードにはツールのすべての引数が完全に表示されます。引数がプラットフォームの表示容量を超える場合は、Converseはツールの実行を拒否し、リクエストが大きすぎて確認できなかった旨をスレッドでユーザーに通知します。

チャットプラットフォームでは、保留中の承認はデフォルトで1時間後に期限切れになります。その期間を変更するには、`config/converse.php`の`turns`配列に秒単位で`approval_ttl`を追加してください：

```php
'turns' => [
    // ...
    'approval_ttl' => 7200,
],
```

Converseは、承認がリクエストされたり決定されたりするにつれて、チャットプラットフォーム上で`ApprovalRequested`と`ApprovalResolved`[イベント](/docs/{{version}}/events)をディスパッチします。各決定を監査またはログに記録するには、`AppServiceProvider`の`boot`メソッドでリスナを登録してください：

```php
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Log;
use Laravel\Converse\Events\ApprovalResolved;

/**
 * Bootstrap any application services.
 */
public function boot(): void
{
    Event::listen(function (ApprovalResolved $event) {
        Log::info('Tool approval resolved.', ['approved' => $event->isApproved()]);
    });
}
```

`web`コネクションでは、代わりにブラウザが承認リクエストを描画・送信し、Converseは`WebApprovalRequested`と`WebApprovalResolved`をディスパッチします。フロントエンドで承認を処理するには、[ブラウザでのツールの承認](#approving-tools-in-the-browser)をご確認ください。

<a name="scheduled-turns"></a>
### スケジュールされたターン

エージェントボットは、Laravelの[タスクスケジューラ](/docs/{{version}}/scheduling)を通してスケジュールで実行できます。`routes/bot.php`で、`schedule`をプロンプトと任意のスケジュール名で呼び出し、`in`で送信先を選んで、任意の[スケジューラ頻度メソッド](/docs/{{version}}/scheduling#schedule-frequency-options)をチェーンしてください：

```php
use App\Ai\Agents\SupportAgent;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', SupportAgent::class)
    ->connection('slack')
    ->schedule('Summarize yesterday and flag anything unusual.', 'daily-summary')
    ->in('slack', '#general')
    ->weekdays()
    ->dailyAt('09:00');
```

第2引数は任意であり、スケジュールに名前を付けることで`converse:schedule:run`でトリガーできるようにします。名前はデフォルトでボット名になるため、ボットが複数のスケジュールを定義する場合は、各スケジュールに一意な名前を付けてください。

`in`メソッドは`#general`などのチャネルIDまたは名前を受け付け、Slackでは`@taylor`などのユーザー名を受け付けてダイレクトメッセージを送信することもできます。`connection`を呼んだ後は、`in`を複数回チェーンして複数の送信先を指定できます。

エージェントが報告するものがないと判断した場合（失敗したデプロイを投稿するよう求められたが失敗がなかった場合など）、Converseは何も送信しません。エージェントが投稿した場合は、ユーザーはボットをメンションせずにそのスレッドで返信できます。

スケジュールはデフォルトでアプリケーションのタイムゾーンを使用します。すべてのスケジュールのデフォルトを変更するには、`.env`に`CONVERSE_SCHEDULES_TIMEZONE`を設定するか、単一のスケジュールに`timezone`をチェーンしてください：

```php
->weekdays()
->dailyAt('09:00')
->timezone('Europe/Lisbon');
```

ローカルマシンなど、スケジュールされたターンをすべて無効にするには、`.env`に`CONVERSE_SCHEDULES_ENABLED=false`を設定してください。

登録されているすべてのスケジュールは`converse:schedule:list`で一覧でき、キューに即座にディスパッチする場合は`converse:schedule:run`を使用してください：

```shell
php artisan converse:schedule:list

php artisan converse:schedule:run support daily-summary
```

> [!NOTE]
> スケジュールされたターンには、実行中の[スケジューラ](/docs/{{version}}/scheduling#running-the-scheduler)とキューワーカの両方が必要です。

<a name="prompting-agents"></a>
### エージェントへのプロンプト送信

アプリケーション内のイベントがエージェントターンをトリガーすべき場合（イベントリスナやキュー投入済みジョブ内の失敗したデプロイなど）、エージェントボットから取得したスレッドで`prompt`を呼び出してください。スケジュールされたターンと同様に、プロンプト送信されたターンはキューで実行されます：

```php
use Laravel\Converse\Facades\Converse;

Converse::bot('support')
    ->thread('slack', '#deployments')
    ->prompt("Deployment {$deployment->id} failed. Find out why and tell the team.");
```

`key`引数を渡すとプロンプトを冪等にできます。Converseは同じスレッドで同じキーを持つ後続のプロンプトを無視します。これにより、再試行されたジョブが重複ターンをトリガーすることを防ぎます：

```php
->prompt('Summarize the incident.', key: "incident-{$incident->id}");
```

受信ユーザーメッセージとは異なり、プロンプト送信されたターンはスレッド内のアクティブなターンを中断せず、終了を待ちます。スケジュールされたターンと同様に、エージェントが報告するものがないと判断した場合はConverseは何も投稿しません。

<a name="handlers"></a>
## ハンドラ

ハンドラボットはAIエージェントの代わりに独自のPHPコードでメッセージに答えます。たとえば、ハンドラボットは誰かが`/deploy`を実行したときにデプロイをトリガーしたり、注文の確認が必要なときにインタラクティブカードを投稿したりします。

<a name="creating-handlers"></a>
### ハンドラの作成

`make:bot` Artisanコマンドを使って`app/Bots`に新しいハンドラを生成してください：

```shell
php artisan make:bot DeployBot
```

Converseは[サービスコンテナ](/docs/{{version}}/container)を通してハンドラを解決します。そのため、コンストラクタに任意の依存関係を型ヒントできます。ハンドラが受け取るべき各イベントタイプについて、そのコントラクトを実装してください：

```php
<?php

namespace App\Bots;

use Laravel\Converse\BotEvents\Message;
use Laravel\Converse\Contracts\HandlesMentions;

class DeployBot implements HandlesMentions
{
    /**
     * Handle a message that mentions the bot.
     */
    public function handleMention(Message $message): void
    {
        $message->thread()->send('Hello, '.($message->user()->name() ?? 'there').'!');
    }
}
```

Converseは`Laravel\Converse\Contracts`にこれらのハンドラコントラクトを提供し、Converseがチェックする順序で一覧します：

<div class="overflow-auto">

| コントラクト | メソッド | 受け取るもの |
| --- | --- | --- |
| `HandlesDirectMessages` | `handleDirectMessage` | ボット宛に直接送信されたメッセージ。 |
| `HandlesSubscribedMessages` | `handleSubscribedMessage` | [サブスクライブ中のスレッド](#subscriptions)のメッセージ。 |
| `HandlesMentions` | `handleMention` | ボットをメンションするメッセージ。 |
| `HandlesMessages` | `handleMessage` | その他のメッセージ。 |
| `HandlesMessageUpdates` | `handleMessageUpdate` | 編集されたメッセージ。 |
| `HandlesMessageDeletions` | `handleMessageDeletion` | 削除されたメッセージ。 |
| `HandlesCommands` | `handleCommand` | スラッシュコマンド。 |
| `HandlesActions` | `handleAction` | ボタンクリックとメニュー選択。 |
| `HandlesReactions` | `handleReaction` | 絵文字リアクション。 |
| `HandlesFallback` | `handleFallback` | 他のメソッドが処理しないあらゆるイベント。 |

</div>

Converseはこのテーブルの最初に一致するメソッドしか呼び出しません。メッセージが複数のコントラクトに一致する場合でも同様です。また、ボット自身がトリガーしたイベントは常に無視します。

`make:bot`で生成されたハンドラは`HandlesMentions`のみを実装します。[ターミナルチャット](#chatting-from-the-terminal)や[Webチャット](#web-chat)では、すべてのメッセージがダイレクトメッセージであるため、Converseはそれらのメッセージを`handleMention`にルーティングし、生成されたハンドラがそのまま使えます。

<a name="bot-events"></a>
### ボットイベント

各ハンドラメソッドは、`Laravel\Converse\BotEvents`からのイベントを受け取ります（`handleMention`に渡される`Message`イベントなど）。すべてのイベントは、イベントの[`Thread`](#threads)を返す`thread`メソッドを提供します：

<div class="overflow-auto">

| イベント | メソッド |
| --- | --- |
| `Message` | `id`, `text`, `user`, `sentAt`, `isMention`, `isDirectMessage`, `isEdited`, `isScheduled`, `attachments`, `batch`, `others`, `addReaction`, `removeReaction` |
| `Command` | `name`, `text`, `user` |
| `Action` | `actionId`, `value`, `messageId`, `user` |
| `Reaction` | `emoji`, `is`, `isAdded`, `messageId`, `user` |
| `MessageUpdated` | `message` |
| `MessageDeleted` | `messageId`, `deletedAt` |

</div>

イベントの`user`メソッドは、`id`、`name`、`username`、`isBot`、`isAnonymous`メソッドを持つ`Laravel\Converse\User`インスタンスを返します。プラットフォームがそれらを提供しない場合は`name`と`username`は`null`を返し、`isAnonymous`はゲストやスケジュールされたターンについて`true`を返します。

`Command`イベントでは、`name`は先頭のスラッシュを除いたコマンド名を返します：

```php
use App\Jobs\DeployApplication;
use Laravel\Converse\BotEvents\Command;

/**
 * Handle a slash command.
 */
public function handleCommand(Command $command): void
{
    match ($command->name()) {
        'deploy' => DeployApplication::dispatch($command->thread()),
        default => $command->thread()->send("Unknown command [/{$command->name()}]."),
    };
}
```

プラットフォームごとに絵文字の名前付けが異なるため、`is`を使ってリアクションを`Emoji`列挙型のケースと比較してください：

```php
use Laravel\Converse\BotEvents\Reaction;
use Laravel\Converse\Enums\Emoji;

/**
 * Handle an emoji reaction.
 */
public function handleReaction(Reaction $reaction): void
{
    if ($reaction->is(Emoji::ThumbsUp) && $reaction->isAdded()) {
        // ...
    }
}
```

<a name="linking-platform-accounts"></a>
### プラットフォームアカウントの連携

すべてのプラットフォームは独自のユーザーIDを割り当てます（Slackの`U0123456789`など）。そのため、同じ人物でもプラットフォームごとに異なるIDを持ちます。Converseは各プラットフォームアカウントをアプリケーションのユーザーの1人に連携できます。まず、連携を保存するマイグレーションを公開して実行してください：

```shell
php artisan vendor:publish --tag=converse-account-migrations

php artisan migrate
```

このマイグレーションはアプリケーションのユーザーを`morphs`カラムに保存します。ユーザーがUUIDキーやULIDキーを持つ場合は、マイグレーション前に公開済みマイグレーションで`uuidMorphs`または`ulidMorphs`に変更してください。

プラットフォームアカウントが連携されると、[ボットイベント](#bot-events)の`account`メソッドはそれを所有するアプリケーションのユーザーを返します。まだ誰もアカウントを連携していない場合は`null`を返します：

```php
public function handleMessage(Message $message): void
{
    $user = $message->account();

    // ...
}
```

エージェントボットのクロージャはWebチャットの[`$participant`](#agent-bots)と受信`$message`の両方を受け取れるため、1つのボット定義で、すべてのコネクションにわたってアプリケーションのユーザーを解決できます：

```php
use App\Ai\Agents\SupportAgent;
use App\Models\User;
use Laravel\Converse\BotEvents\Message;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', fn (?User $participant, Message $message) => new SupportAgent(
    $participant ?? $message->account(),
))->connection('web', 'slack', 'telegram');
```

<a name="requiring-linked-accounts"></a>
#### 連携済みアカウントの必須化

アカウントを連携した人にのみ答えるには、ボットに`RequireLinkedAccount`[ミドルウェア](#middleware)を追加してください：

```php
use Laravel\Converse\Accounts\RequireLinkedAccount;

Converse::agent('support', SupportAgent::class)
    ->connection('slack', 'telegram', 'github')
    ->middleware(RequireLinkedAccount::class);
```

このミドルウェアは連携済みアカウントを持たない人からのイベントを破棄し、代わりにリンクを送信します。リンクを開いた人はそのプラットフォームアカウントの所有者になるため、ミドルウェアは送信者本人だけが見られる場所にのみリンクを送ります：ユーザーが書いた元のダイレクトメッセージ、一時メッセージとしてのSlack、Telegramではダイレクトメッセージです。ボットがTelegramユーザーに先にメッセージを送れない場合は、ダイレクトメッセージを送るよう求めます。ユーザーが連携するまで、ボットは同じリンクを提供し続けます。他のボットやTelegramチャネルからのイベントは連携できないため、ミドルウェアはリンクを送らずに破棄します。ミドルウェアはWebチャットやターミナルには適用されません。そこでは[コネクションのガードとゲスト設定](#web-chat)が誰がチャットできるかを決め、`account`メソッドは`null`を返します。

リンクは`web`ミドルウェアと`auth`ミドルウェアの背後にある、アプリケーション内の確認ページを開きます。[Laravel Fortify](/docs/{{version}}/fortify)と同様に、Converseはこのページを同梱しません。そのため、`linkAccountView`メソッドを使って描画方法をConverseに指示すべきです（通常はアプリケーションの`AppServiceProvider`の`boot`メソッドで）。クロージャはプラットフォームアカウントを表す`PendingLink`を受け取ります：

```php
use Laravel\Converse\Accounts\PendingLink;
use Laravel\Converse\Facades\Converse;

Converse::linkAccountView(fn (PendingLink $link) => view('accounts.link', [
    'platform' => $link->platform(),
    'handle' => $link->user()->username() ?? $link->user()->id(),
    'action' => $link->url(),
]));
```

ページではサインイン済みユーザーに確認を求め、リンクの`url`へ`POST`リクエストを送信すべきです。誰かがユーザーにそのユーザー自身のリンクを送って開くよう頼むことがあり、確認するとその人のチャットアカウントがユーザーとして動作できるようになります。そのため、ページにはプラットフォームとアカウントのハンドルを表示し、ボットにリンクを求めた場合にのみ進むようユーザーに伝えるべきです。表示名は偽装できるため、名前ではなくハンドルを表示してください：

```blade
<form method="POST" action="{{ $action }}">
    @csrf

    <p>Connect the {{ $platform }} account <strong>{{ $handle }}</strong> to your account?</p>

    <p>Only continue if you asked the bot for this link yourself.</p>

    <button type="submit">Connect</button>
</form>
```

ユーザーが確認すると、Converseはアカウントを連携し、`Laravel\Converse\Events\AccountLinked`イベントをディスパッチし、`converse.linked`としてコネクション名をセッションにフラッシュしながらブラウザを`/`にリダイレクトします。その後、ボットはユーザーにアカウントが接続されたことを伝え、連携前にユーザーが送信したメッセージに答えます。そのため、再送信する必要はありません。リダイレクトパス、これらのルートをガードするミドルウェア、リンクが有効な秒数は、`config/converse.php`設定ファイルの`accounts`セクションで変更できます。

GitHubではすべてのコメントが公開されるため、ボットは代わりにGitHubでユーザーにサインインさせるリンクを投稿します。サインインによりGitHubアカウントの所有者が証明されるため、リンクを開いた他人は自分のアカウントしか連携できません。これに対応するには、GitHub AppのクライアントIDとクライアントシークレットを`.env`ファイルに追加し、アプリのコールバックURLとして`https://example.com/converse/accounts/github/callback`を追加してください。`converse:setup`コマンドはアプリ作成時に両方を行います。すでに存在するアプリについては、クライアントシークレットを生成し、GitHub上のアプリ設定でコールバックURLを追加してください。また、`config/converse.php`設定ファイルを公開している場合は、その`github`コネクションに`client_id`と`client_secret`オプションを追加してください：

```ini
GITHUB_CLIENT_ID=Iv1.0123456789abcdef
GITHUB_CLIENT_SECRET=your-client-secret
```

GitHubログインは変わることがあり、新しいユーザーが他人が放棄したログインを引き継ぐこともあります。このため、Converseは各GitHubアカウントを数値IDで連携します。その数値IDは各コメントのWebフックから読み取られます。そのため、リンクがログインを新しい所有者へと辿ることは決してありません。

<a name="linking-accounts-from-your-application"></a>
#### アプリケーションからのアカウント連携

ユーザーは、設定ページなど、アプリケーションからも連携を開始できます。`linkCode`メソッドは、指定したユーザーとコネクションに対する短期有効なコードを作成します：

```php
use Laravel\Converse\Facades\Converse;

$code = Converse::linkCode($request->user(), 'telegram');

$code->code(); // link-...
$code->url();  // https://t.me/your_bot?start=link-...
```

ユーザーがダイレクトメッセージでコードをボットに送信すると、Converseはそのプラットフォームアカウントをそのユーザーに連携し、アカウントが接続された旨を返信します。最初にコードを送信した人が連携されるため、コードはサインイン済みユーザーにのみ表示すべきです。各コードは1回だけ有効であり、ボットが読めるチャネルやグループに投稿されたコードは直ちに無効になります。コードは、すでに別のユーザーに連携済みのプラットフォームアカウントを移動することは決してありません（その場合は、そのユーザーがまず連携を解除しなければなりません）。Telegramでは、`url`メソッドはボットとのチャットを開いてユーザー用のコードを送信するリンクを返します。GitHubでは、GitHubでユーザーにサインインさせるURLを返します。Slackでは`url`は`null`を返すため、コードを表示し、ダイレクトメッセージでボットに送信するようユーザーに求めるべきです。

アカウントを自分で連携、検索、解除するには、`linkAccount`、`linkedAccount`、`unlinkAccount`メソッドを使用してください。すべての連携は`Laravel\Converse\Models\LinkedAccount`モデルとして保存されるため、`User`モデルにリレーションシップを追加してユーザーの連携を一覧したり削除したりできます：

```php
use Illuminate\Database\Eloquent\Relations\MorphMany;
use Laravel\Converse\Facades\Converse;
use Laravel\Converse\Models\LinkedAccount;

Converse::linkAccount('slack', 'U0123456789', $user);

Converse::linkedAccount('slack', 'U0123456789'); // App\Models\User

Converse::unlinkAccount('slack', 'U0123456789');

/**
 * Get the user's linked chat accounts.
 */
public function linkedAccounts(): MorphMany
{
    return $this->morphMany(LinkedAccount::class, 'account');
}
```

<a name="subscriptions"></a>
### サブスクリプション

ハンドラが別のメンションなしにそのスレッドのすべての後続メッセージを受け取るべき場合は、スレッドで`subscribe`を呼び出してください。Converseはサブスクライブ中のスレッドの後続メッセージを`handleSubscribedMessage`にルーティングします：

```php
use Laravel\Converse\BotEvents\Message;

/**
 * Handle a message that mentions the bot.
 */
public function handleMention(Message $message): void
{
    $message->thread()->subscribe();
}
```

スレッドの監視を停止するには`unsubscribe`を、ボットが現在サブスクライブしているかを確認するには`isSubscribed`を呼び出してください。

<a name="batched-messages"></a>
### バッチされたメッセージ

ハンドラボットがターン中や[デバウンス中](#debouncing-messages)に届いたメッセージは、次のターンまで待機し、Converseは最新のメッセージをハンドラに渡します。`batch`を呼び出すと、ターン内のすべてのメッセージを古い順にイテレートできます：

```php
foreach ($message->batch() as $turnMessage) {
    // ...
}
```

最新のメッセージを除く同じメッセージを取得するには、`others`を呼び出してください。

<a name="combining-agents-and-handlers"></a>
### エージェントとハンドラの組み合わせ

オープンエンドな会話をAIエージェントに処理させ、スラッシュコマンドやボタンクリックなどの特定イベントを独自のPHPコードに処理させたい場合があります。`routes/bot.php`でエージェントボットの`handler`にハンドラクラスを渡してください：

```php
use App\Ai\Agents\SupportAgent;
use App\Bots\SupportBot;
use Laravel\Converse\Facades\Converse;

Converse::agent('support', SupportAgent::class)
    ->handler(SupportBot::class)
    ->connection('slack');
```

ハンドラは、実装するコントラクトがカバーするすべてのイベントタイプを受け取ります。エージェントは残りのメンション、ダイレクトメッセージ、サブスクライブ中のスレッドやボットが開始したスレッドのメッセージ、ボタンクリック、[スケジュールされた](#scheduled-turns)ターンや[プロンプト送信された](#prompting-agents)ターンを受け取り続けます。ハンドラが`HandlesFallback`を実装している場合、`handleFallback`はハンドラもエージェントも主張しないイベントのみを受け取ります。

`HandlesMessages`は、メンションやダイレクトメッセージを含め、他のハンドラコントラクトが主張しないすべてのメッセージを捕捉することに注意してください。ハンドラが`HandlesMessages`を実装している場合、エージェントはボタンクリックとスケジュールされたターンやプロンプト送信されたターンのみに答えます。

<a name="threads"></a>
## スレッド

`Laravel\Converse\Thread`は、SlackスレッドやGitHub issueなど、プラットフォーム上の1つの会話スレッドを表します。AIツール内では、[スレッドコンテキスト](#using-the-current-thread-in-tools)を通してアクティブなスレッドにアクセスしてください。

ターン外、たとえばキュー投入済みジョブから投稿するには、任意のボットで`thread`を使ってスレッドを取得してください。コネクション名、チャネルIDまたは名前、任意のスレッドIDを渡してください。スレッドIDがない場合、Converseはチャネルに直接投稿します（GitHubはこれをサポートしません）：

```php
use Laravel\Converse\Facades\Converse;

$channel = Converse::bot('support')->thread('slack', '#support');

$thread = Converse::bot('support')->thread('slack', '#support', '1712345678.000100');

$issue = Converse::bot('support')->thread('github', 'laravel/converse', '42');
```

`Converse::bot`は、エージェントボットでもハンドラボットでも、登録されている任意のボットを返します。[スケジュールされたターン](#scheduled-turns)の`in`と同様に、`thread`は`#support`などのチャネル名をプラットフォームIDに解決します。

後でスレッドに返信するには（長時間実行ジョブが完了したときなど）、スレッドの`connection`、`channel()->id()`、`id`値を保存し、`thread`に渡し戻してください：

```php
$order->update([
    'chat_connection' => $thread->connection(),
    'chat_channel' => $thread->channel()->id(),
    'chat_thread' => $thread->id(),
]);

Converse::bot('support')
    ->thread($order->chat_connection, $order->chat_channel, $order->chat_thread)
    ->send('Your order has shipped.');
```

<a name="sending-messages"></a>
### メッセージの送信

文字列、`Markdown`インスタンス、または[カード](#cards)を`send`に渡してください。`SentMessage`インスタンスを返します：

```php
use Laravel\Converse\Markdown;

$thread->send('Deployment complete.');

$thread->send(Markdown::make('**Deployed**. See the [release notes](https://example.com).'));
```

ユーザーをメンションするには、`Markdown`メッセージ内に`$thread->mention($user)`を埋め込んでください：

```php
$thread->send(Markdown::make('Reviewed by '.$thread->mention($message->user())));
```

`sendEphemeral`を呼び出すと、イベントをトリガーしたユーザーにのみ表示されるメッセージを送信できます。一時メッセージがないプラットフォームでは、代わりにユーザーにダイレクトメッセージを送信し、ダイレクトメッセージ内では通常の返信を送信します。ターン外では、受信者を第2引数に渡してください：

```php
$message->thread()->sendEphemeral('Only you can see this message.');

$thread->sendEphemeral('Only you can see this message.', $userId);
```

GitHubは一時メッセージもダイレクトメッセージもサポートしていないため、GitHubでは`sendEphemeral`は`UnsupportedCapabilityException`を投げます。

<a name="editing-deleting-and-reacting"></a>
### 編集、削除、リアクション

`send`が返した`SentMessage`を編集、削除し、リアクションを付けることができます：

```php
use Laravel\Converse\Enums\Emoji;

$sent = $thread->send('Working on it...');

$sent->edit('All done!');
$sent->addReaction(Emoji::ThumbsUp);
$sent->removeReaction(Emoji::ThumbsUp);
$sent->delete();
```

ハンドラでは受信`Message`に直接リアクションを付けることもできます（ボットが受け取ったことを確認するなど）：

```php
$message->addReaction(Emoji::Eyes);
```

メッセージIDしか持っていない場合（`Action`イベントや`Reaction`イベントの`$action->messageId()`など）、スレッドで`edit`、`delete`、`addReaction`、`removeReaction`を呼び出してください：

```php
$thread->edit($messageId, 'All done!');

$thread->addReaction($messageId, Emoji::ThumbsUp);
```

`Emoji`列挙型ケースに加えて、リアクションメソッドは`'👀'`や`'eyes'`などの絵文字文字または短縮コードを受け付けます。各プラットフォームはボットが使用できるリアクションを制限します。`ThumbsUp`、`ThumbsDown`、`Heart`、`Party`、`Eyes`はSlack、Telegram、GitHubで機能します。

> [!NOTE]
> Telegramではボットからのリアクションはメッセージあたり1つまで許可されるため、新しいリアクションを追加すると前のものが置き換えられます。

<a name="typing-indicators"></a>
### 入力中インジケーター

`updateStatus`を呼び出すとプラットフォームの入力中インジケーターを表示し、`clearStatus`で非表示にします。Slackと`converse:chat`は渡したステータステキストも表示します（省略した場合は「is thinking...」がデフォルトです）。Slackはステータステキストをスレッド内でのみ表示し、TelegramとTeamsはテキストを無視します。GitHubのような入力中インジケーターがないプラットフォームでは、両メソッドとも何も行いません：

```php
$thread->updateStatus('Searching the docs...');

$thread->clearStatus();
```

<a name="thread-metadata"></a>
### スレッドメタデータ

各スレッドは、ボットがターン間で状態を保持できるよう、キーと値のメタデータをデータベースに永続化できます：

```php
$thread->putMeta('step', 'awaiting-order-number');

$step = $thread->meta('step', 'start');

$thread->forgetMeta('step');
```

キーがまだ存在しない可能性がある場合は、`meta`の第2引数にデフォルト値を渡してください。

<a name="message-history"></a>
### メッセージ履歴

`messages`を呼び出すと、スレッドから最新順に最大500件のメッセージを取得できます。すでに読んだ最も古いメッセージIDを`cursor`に渡すと、さらに過去へページングできます。TelegramやTeamsのように履歴APIがないプラットフォームでは、代わりにそのスレッドについてデータベースに保存されたメッセージをConverseが返します：

```php
foreach ($thread->messages(limit: 20) as $message) {
    // ...
}

$older = $thread->messages(limit: 20, cursor: $message->id());
```

`users`を呼び出すとボットを除くスレッドの人間参加者を一覧でき、`attachments`を呼び出すとスレッドについてConverseが保存したすべての添付ファイルを一覧できます。ユーザーの詳細を検索するには`getUser`を呼び出してください（ユーザールックアップをサポートしないプラットフォームでは`null`を返します）：

```php
$user = $thread->getUser($userId);
```

<a name="channels-and-direct-messages"></a>
### チャネルとダイレクトメッセージ

スレッド内で返信する代わりに親チャネルに投稿するには、`forChannel`を呼び出してください。チャネル自体を対象とする`Thread`を返します。すべてのGitHubコメントはissueまたはpull request上に存在するため、GitHubではチャネルスレッドは利用できません：

```php
$thread->forChannel()->send('Deployment v2.0 is live.');
```

`channel`を呼び出すと、`id`、`name`、`memberCount`、`isDirectMessage`メソッドを持つ`Channel`インスタンスを取得できます。プラットフォームが提供しないフィールドは`null`です。

ユーザーとのダイレクトメッセージを開始するには、ボットで`directMessage`を呼び出してください：

```php
use Laravel\Converse\Facades\Converse;

Converse::bot('support')
    ->directMessage('slack', $userId)
    ->send('Your export is ready.');
```

Telegramでは、ボットはすでにチャットを開始したユーザーにのみダイレクトメッセージを送信できます。

<a name="capabilities"></a>
### ケイパビリティ

各プラットフォームは異なる機能セットをサポートします。編集、削除、リアクション、添付ファイルの送信、一時メッセージの送信、ダイレクトメッセージの開始を、サポートしていないプラットフォームで行おうとすると、Converseは`UnsupportedCapabilityException`を投げます。事前に`supports`と`Capability`列挙型でサポートを確認してください：

```php
use Laravel\Converse\Enums\Capability;

if ($thread->supports(Capability::EditMessage)) {
    $sent->edit('Updated.');
}
```

このテーブルは、最も一般的な`Capability`列挙型ケースをどのプラットフォームがサポートするかを示します：

<div class="overflow-auto">

| ケイパビリティ | Slack | Telegram | GitHub | Teams |
| --- | --- | --- | --- | --- |
| `EditMessage` | はい | はい | はい | はい |
| `DeleteMessage` | はい | はい | はい | はい |
| `AddReaction` | はい | はい | はい | いいえ |
| `RemoveReaction` | はい | はい | はい | いいえ |
| `UpdateStatus` | はい | はい | いいえ | はい |
| `SendAttachment` | はい | はい | いいえ | いいえ |
| `DownloadAttachment` | はい | はい | いいえ | いいえ |
| `SendEphemeralMessage` | はい | いいえ | いいえ | いいえ |
| `OpenDirectMessage` | はい | はい | いいえ | いいえ |
| `ListMessages` | はい | いいえ | はい | いいえ |
| `GetUser` | はい | いいえ | はい | いいえ |
| `GetChannel` | はい | はい | はい | いいえ |

</div>

<a name="cards"></a>
## カード

カードは、各ドライバがネイティブに描画する構造化メッセージです。SlackはBlock Kitブロックを受け取り、Telegramはインラインキーボード付きのフォーマット済みテキストを受け取り、GitHubはGitHub Flavored Markdownを受け取り、Microsoft TeamsはAdaptive Cardsを受け取ります。`web`コネクションでは、カードはボタンやメニューなしでフォールバックテキストのみを描画します：

```php
use Laravel\Converse\Cards\Actions;
use Laravel\Converse\Cards\Button;
use Laravel\Converse\Cards\Card;
use Laravel\Converse\Cards\Field;
use Laravel\Converse\Cards\Fields;
use Laravel\Converse\Cards\Text;

$thread->send(
    Card::make('Refund request')
        ->withChildren(
            Text::make('**Order #1042** on the _Pro_ plan'),
            Fields::make(Field::make('Amount', '$49.00')),
            Actions::make(
                Button::make('approve-refund')
                    ->withLabel('Approve')
                    ->withValue('1042')
                    ->primary(),
                Button::make('deny-refund')
                    ->withLabel('Deny')
                    ->withValue('1042')
                    ->danger(),
            ),
        )
        ->withFallback('Refund request for order #1042'),
);
```

Slackは通知にフォールバックテキストを表示し、他のプラットフォームはカードに表示可能なコンテンツがないときにそれを使用します。フォールバックテキストを省略すると、Converseはカードのタイトルにフォールバックします。`Laravel\Converse\Cards`名前空間は次の要素を提供します：

<div class="overflow-auto">

| 要素 | 説明 |
| --- | --- |
| `Text` | Markdownテキストのブロック。 |
| `Image` | 任意のaltテキストを持つ画像。 |
| `Fields`と`Field` | ラベルと値のペア。 |
| `Table` | ヘッダ、行、任意のキャプション。 |
| `Section` | 要素のグループ。 |
| `Divider` | 区切り。 |
| `Link` | リンク。 |
| `Actions` | コントロールの行。 |
| `Button` | ボットにアクションを送信するボタン。 |
| `LinkButton` | URLを開くボタン。 |
| `Select`と`RadioSelect` | オプションのメニュー。 |

</div>

カードとその要素は不変です。`withLabel`や`primary`などのメソッドは新しいインスタンスを返すため、チェーンするか、返されたインスタンスを変数に代入してください。

カードがプラットフォームの制限を超えると、Converseは`InvalidCardException`を投げます（例：`Actions`行のコントロールが25個を超える、`Select`のオプションが100個を超えるなど）。

<a name="handling-button-clicks"></a>
### ボタンクリックの処理

ユーザーが`Button`をクリックすると、ハンドラが`HandlesActions`を実装している場合に、Converseは`Action`イベントをハンドラの`handleAction`メソッドに渡します。`actionId`を呼び出すとボタンのIDを読み取り、`value`を呼び出すとその値を読み取れます。通常はクリック処理後にカードを編集して、ボタンが再びクリックできないようにします：

```php
use App\Models\Order;
use Laravel\Converse\BotEvents\Action;

/**
 * Handle a button click or menu selection.
 */
public function handleAction(Action $action): void
{
    if ($action->actionId() !== 'approve-refund') {
        return;
    }

    Order::findOrFail($action->value())->refund();

    if ($action->messageId() !== null) {
        $action->thread()->edit($action->messageId(), "Refund for order #{$action->value()} approved.");
    }
}
```

ボットで処理する代わりにクリックを別のアプリケーションに転送するには、公開HTTPS URLで`withCallbackUrl`を呼び出してください。Converseはキュー投入済みジョブから各クリックを投稿し、`once`をチェーンすると最初のクリックのみを配信します：

```php
use Laravel\Converse\Cards\Button;

Button::make('approve-refund')
    ->withLabel('Approve')
    ->withCallbackUrl('https://example.com/webhooks/refunds')
    ->once();
```

各コールバックリクエストは、`type`、`actionId`、`value`、`user`、`threadId`、`messageId`、`deliveryId`を含むJSONボディを送信します。`Converse-Delivery`ヘッダにも現れる`deliveryId`値は再試行間でも同一に保たれるため、配信の重複排除ができます。

Converseはコールバックボタンを30日間キャッシュします。`once`ボタンの初回クリック後、またはボタンが期限切れになった後は、クリックは通常の`Action`イベントとしてボットにフォールバックします。そのため、`handleAction`は想定しないアクションIDを無視すべきです。

Converseはすべてのコールバックリクエストに`CONVERSE_CALLBACKS_SIGNING_SECRET`を使って署名します。これは専用のランダムシークレットに設定しなければなりません。このシークレットなしでコールバックボタンを送信すると`InvalidActionCallbackException`を投げます。受信アプリケーションもConverseを使用している場合は、エンドポイントに`converse.signed`ミドルウェアを付与してください。署名が無効、タイムスタンプが5分を超えてずれている、nonceがリプレイされている場合に、`converse.signed`は`403`で応答します。ConverseはCSRFトークンを送信しないため、ルートは`routes/api.php`で定義するか、CSRF保護から除外してください：

```php
use Illuminate\Support\Facades\Route;

Route::post('/webhooks/refunds', function () {
    // ...
})->middleware('converse.signed');
```

タイムスタンプウィンドウを狭めたり広げたりするには、ミドルウェアパラメータとして秒数を渡してください：

```php
->middleware('converse.signed:60');
```

受信アプリケーションがConverseを使用していない場合は、共有シークレットを`services.converse.signing_secret`などの設定値に保存し、`Converse-Signature`を自分で検証してください。そのヘッダには`v1=`の後に、`Converse-Timestamp`、`Converse-Nonce`、生のリクエストボディをピリオドで連結したもののHMAC SHA-256ハッシュが入ります。`Converse-Timestamp`が古すぎるリクエストは拒否してください：

```php
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::post('/webhooks/refunds', function (Request $request) {
    $payload = $request->header('Converse-Timestamp').'.'.$request->header('Converse-Nonce').'.'.$request->getContent();

    $signature = 'v1='.hash_hmac('sha256', $payload, config('services.converse.signing_secret'));

    abort_unless(hash_equals($signature, (string) $request->header('Converse-Signature')), 403);
    abort_unless(abs(time() - (int) $request->header('Converse-Timestamp')) <= 300, 403);

    // ...
});
```

<a name="menus"></a>
### メニュー

`Select`要素と`RadioSelect`要素も、ユーザーがオプションを選ぶと`Action`イベントを送信します。`actionId`はメニューのIDを返し、`value`は選択されたオプションの値を返します：

```php
use Laravel\Converse\Cards\Actions;
use Laravel\Converse\Cards\Select;

Actions::make(
    Select::make('priority')
        ->withPlaceholder('Choose a priority')
        ->option('High', 'high')
        ->option('Low', 'low'),
);
```

Slackは`Select`をドロップダウンメニューとして、`RadioSelect`をラジオボタンとして描画します。Telegramは各オプションをボタンとして描画し、Teamsは`Select`をドロップダウンとして、`RadioSelect`を送信ボタン付きラジオボタンとして描画し、GitHubはオプションをテキストとして描画します。

<a name="link-buttons"></a>
### リンクボタン

ボタンがボットに`Action`イベントを送信する代わりにユーザーのブラウザでURLを直接開くべき場合は、`LinkButton`を使用してください：

```php
use Laravel\Converse\Cards\LinkButton;

LinkButton::make('View the order', 'https://example.com/orders/1042');
```

<a name="raw-platform-payloads"></a>
### プラットフォームの生ペイロード

`Card`が提供する範囲を超えるプラットフォーム固有のフォーマットが必要な場合は、ドライバ名と生ペイロードを`withRaw`に渡してください。他のプラットフォームは引き続き標準カードを描画します：

```php
use Laravel\Converse\Cards\Card;
use Laravel\Converse\Cards\Text;

Card::make('Release notes')
    ->withChildren(Text::make('Version 2.0 has shipped.'))
    ->withRaw('slack', ['blocks' => [
        ['type' => 'section', 'text' => ['type' => 'mrkdwn', 'text' => '*Version 2.0* has shipped.']],
    ]]);
```

GitHubについては、コメントのMarkdownを生ペイロードの`body`キーに入れてください：

```php
->withRaw('github', ['body' => "> [!TIP]\n> **Version 2.0** has shipped."]);
```

Microsoft Teamsについては、Adaptive Card自体を生ペイロードとして渡してください：

```php
->withRaw('teams', [
    'type' => 'AdaptiveCard',
    'version' => '1.5',
    'body' => [['type' => 'TextBlock', 'text' => '**Version 2.0** has shipped.', 'wrap' => true]],
]);
```

<a name="attachments"></a>
## 添付ファイル

メッセージをボットに渡す前に、Converseは添付ファイルをダウンロードし、設定済みの添付ファイルディスクに保存します。保存済みファイルは`$message->attachments()`で読み取ってください：

```php
foreach ($message->attachments() as $attachment) {
    $name = $attachment->name();
    $mimeType = $attachment->mimeType();
    $contents = $attachment->contents();

    $attachment->store('exports/'.$name);
}
```

デフォルトでは、Converseはメッセージあたり最大5ファイルまで、各ファイル最大10MBまでを受け付けます（画像、PDF、プレーンテキスト、CSVファイルに限定）。Converseはファイル名ではなく内容から各ファイルのMIMEタイプを検証します。これらの制限は`config/converse.php`の`attachments`で調整でき、`mime_types`は`image/*`などのワイルドカードを受け付けます。同じ制限は[`web`コネクション](#web-chat)のアップロードにも適用されます。これを超えるメッセージは`422`レスポンスで拒否されます。

これらのチェックに失敗したファイルは保存されません。スキップされたファイルは`unavailableAttachments`で確認し、各ファイルが拒否された理由は`unavailable`で読み取ってください：

```php
foreach ($message->unavailableAttachments() as $attachment) {
    $message->thread()->send(
        "I skipped {$attachment->name()}: {$attachment->unavailable()}."
    );
}
```

GitHubはボットに添付ファイルを送信しないため、GitHubでは`attachments`は常に空のコレクションを返します。

> [!WARNING]
> ユーザーがこれらのファイルをアップロードするため、Converseは公開ディスクへの保存を拒否します。キューワーカがWebサーバとは別のサーバで実行される場合は、両プロセスがファイルにアクセスできるよう、S3などの[オブジェクトストレージ](#database-and-cache)を使用してください。

ボットからファイルを送信するには、`Attachment`インスタンスと任意のキャプションを`sendAttachment`に渡してください：

```php
use Laravel\Converse\Attachment;

$thread->sendAttachment(Attachment::fromStorage('reports/summary.pdf'), "This month's summary.");

$thread->sendAttachment(Attachment::fromPath(storage_path('app/exports/orders.csv')));

$thread->sendAttachment(Attachment::fromContents($csv, 'export.csv', 'text/csv'));
```

<a name="web-chat"></a>
## Webチャット

ConverseはアプリケーションのWebページ内に直接チャットを動かすこともできます。Webチャットは、`web`コネクションに登録されたボットと、`@laravel/converse-react`または`@laravel/converse-vue`の`Chat`コンポーネントをペアにします。

`converse:install`中のWebチャットプロンプトに「はい」と答えると、すべてがスカフォールドされます：`assistant`が`web`コネクションに登録され、Webチャットマイグレーションが公開され、チャットページとそのコンポーネントが公開され、`/chat`ルートが追加され、フロントエンドパッケージのインストールとビルドが提案されます。

インストーラはチャットページを`resources/js/pages`に、そのコンポーネントを`resources/js/components/converse`に公開します。そこでは自由にカスタマイズできます。`converse:install`の再実行で`--force`を渡さない限り、公開済みファイルが上書きされることは決してありません。

<a name="rendering-the-chat"></a>
### チャットの描画

Webチャットを手作業で配線するには、まずWebチャットマイグレーションを公開して実行してください。各Webターンとそのイベントを保存するテーブルを作成します：

```shell
php artisan vendor:publish --tag=converse-web-migrations

php artisan migrate
```

次に、`routes/bot.php`でボットを`web`コネクションに登録してください：

```php
use App\Ai\Agents\Assistant;
use Laravel\Converse\Facades\Converse;

Converse::agent('assistant', Assistant::class)
    ->connection('web');
```

`web`コネクション上のエージェントはAI SDKの`RemembersConversations`トレイトを使用しなければなりません。Converseはエージェントが保存した会話からブラウザのメッセージトランスクリプトを読み取るためです。

ハンドラボットも`web`コネクションで機能します。すべてのWebメッセージはダイレクトメッセージとして届き、`HandlesDirectMessages`も`HandlesMessages`も実装しないハンドラはそれらを`handleMention`で受け取ります。

`web`コネクションは、メッセージ送信、イベントストリーミング、添付ファイルのダウンロード、ターンのキャンセル用のルートを登録します。これらのルートは`config/converse.php`の`middleware`の下に一覧されたすべてのミドルウェアを適用します（デフォルトは`['web']`）。[ボットミドルウェア](#middleware)もWebターンで実行されます。

次に、`Converse::chat`でチャットpropsをInertiaページに渡してください。そのpropsには、認証済みユーザーとボットとの最新のスレッド、およびボットのエンドポイントのURLが含まれます。サインイン済みユーザーがチャットを所有するよう、ページルートを`auth`ミドルウェアで保護してください。[ゲストを許可](#allowing-guests)しない限り、認証済みユーザーなしで`Converse::chat`を呼び出すと`AuthenticationException`を投げ、ボットのルートは`401`で応答します：

```php
use Illuminate\Support\Facades\Route;
use Inertia\Inertia;
use Laravel\Converse\Facades\Converse;

Route::get('/chat', function () {
    return Inertia::render('Chat', [
        'chat' => Converse::chat('assistant'),
    ]);
})->middleware('auth')->name('chat');
```

フレームワーク用のフロントエンドパッケージをインストールしてください：

```shell tab=React
npm install @laravel/converse-react
```

```shell tab=Vue
npm install @laravel/converse-vue
```

最後に、ページの`chat` propで`Chat`コンポーネントを描画してください。そのレンダプロップまたはスロットは、スレッドの`messages`、ユーザーの下書き用の`composer`、`isAwaitingContent`を公開します。`composer.submit`を呼び出すと下書きを送信してクリアし、`composer.clear`は送信せずに空にします。返信がまだコンテンツなしで始まった間は`isAwaitingContent`が`true`を返すため、「Thinking...」インジケーターを表示できます：

```tsx tab=React
import { Chat } from "@laravel/converse-react";
import type { ChatPayload } from "@laravel/converse-react";

export default function ChatPage({ chat }: { chat: ChatPayload }) {
    return (
        <Chat chat={chat}>
            {({ messages, composer, isAwaitingContent }) => (
                <>
                    {messages.map((message) => (
                        <div key={message.key}>
                            <strong>{message.role}</strong>
                            <p>{isAwaitingContent(message) ? "Thinking..." : message.content}</p>
                        </div>
                    ))}

                    <form
                        onSubmit={(event) => {
                            event.preventDefault();
                            composer.submit();
                        }}
                    >
                        <input
                            value={composer.draft}
                            onChange={(event) => composer.setDraft(event.target.value)}
                        />

                        <button type="submit">Send</button>
                    </form>
                </>
            )}
        </Chat>
    );
}
```

```vue tab=Vue
<script setup lang="ts">
import { Chat } from "@laravel/converse-vue";
import type { ChatPayload } from "@laravel/converse-vue";

defineProps<{ chat: ChatPayload }>();
</script>

<template>
    <Chat :chat v-slot="{ messages, composer, isAwaitingContent }">
        <div v-for="message in messages" :key="message.key">
            <strong>{{ message.role }}</strong>
            <p>{{ isAwaitingContent(message) ? "Thinking..." : message.content }}</p>
        </div>

        <form @submit.prevent="composer.submit()">
            <input v-model="composer.draft" />

            <button type="submit">Send</button>
        </form>
    </Chat>
</template>
```

各メッセージの`content`プロパティはその全文を保持します。ターンにツール呼び出しや推論が含まれる場合は、代わりに`message.parts`を描画して、各部分を届いた順に表示してください。`isAwaitingContent`とは異なり、`isAwaitingNextPart`はツール呼び出しが終わってモデルが次の部分を準備している間も`true`を返します。そのため、返信が再開するまで「Thinking...」インジケーターを部分の下に表示し続けられます。

`WebSearch`や`WebFetch`などのAIプロバイダ自体が実行するツールは、呼び出しごとに単一の`provider-tool`パートとして表示されます。`toolName`はツールの名前を保持し、`state`は`running`から`complete`または`error`へ遷移し、`data`は検索クエリなどのプロバイダの最新詳細を保持します。

各メッセージの`citations`配列は、引用されたすべてのソースを1回ずつ一覧します。各エントリは`title`、`url`、`host`（`laravel.com`など）を提供するため、返信の下に引用を表示できます。

返信がストリーミングされるにつれて各新しいプロンプトをトランスクリプトの先頭までスクロールするには、[トランスクリプトのスクロール](#scrolling-the-transcript)をご確認ください。

チャットの`status`値は現在の状態を追跡します：`ready`、`submitted`、`streaming`、`resuming`、`error`。たとえば、`status`が`submitted`または`streaming`の間はステータスメッセージを表示してください：

```tsx tab=React
<Chat chat={chat}>
    {({ messages, composer, status }) => (
        <>
            {/* ... */}

            {(status === "submitted" || status === "streaming") && <p>Answering...</p>}
        </>
    )}
</Chat>
```

```vue tab=Vue
<Chat :chat v-slot="{ messages, composer, status }">
    <!-- ... -->

    <p v-if="status === 'submitted' || status === 'streaming'">Answering...</p>
</Chat>
```

ターン中に送信されたメッセージは[自動的にキューに入れられる](#sending-messages-from-the-browser)ため、ボットが返信している間にinputを無効にする必要はありません。

メッセージの`id`はターンが終わると永続化されたデータベースIDに更新されますが、`key`は一定に保たれます。ReactやVueがターンの終わりにメッセージをリマウントしないよう、描画するメッセージは常に`message.key`でキー付けしてください。

ConverseはHTMLではなくMarkdownをブラウザにストリーミングします。返信のストリーミング中は、そのMarkdownが一時的に不完全になる場合があります（閉じられていないリンクなど）。`message.content`を`renderStreamingMarkdown`に渡してください。安全でない入力をエスケープし、Reactの`dangerouslySetInnerHTML`やVueの`v-html`に安全なHTMLを返します：

```tsx tab=React
import { renderStreamingMarkdown } from "@laravel/converse-react";

{messages.map((message) => (
    <div
        key={message.key}
        dangerouslySetInnerHTML={{ __html: renderStreamingMarkdown(message.content) }}
    />
))}
```

```vue tab=Vue
<script setup lang="ts">
import { renderStreamingMarkdown } from "@laravel/converse-vue";
</script>

<template>
    <div
        v-for="message in messages"
        :key="message.key"
        v-html="renderStreamingMarkdown(message.content)"
    />
</template>
```

<a name="scrolling-the-transcript"></a>
#### トランスクリプトのスクロール

ほとんどのAIチャットインターフェイスと同様に、`Chat`は各新しいユーザープロンプトをトランスクリプトの先頭までスクロールし、返信がその下にストリーミングされる間そこに固定できます。ユーザーは画面の下部を追いかけるのではなく、回答を1行目から読みます。

この動作を有効にするには、`composer.container`をスクロール可能なトランスクリプト要素の`ref`として付与し、すべてのユーザーメッセージ要素に`promptAttribute`を追加し、トランスクリプトの末尾に`composer.spacerStyle`を持つ空要素を配置してください。スペーサーにより、最新のプロンプトが先頭までスクロールするのに十分な空間が下部に作られます。

トランスクリプトコンテナがページではなくスクロールされるため、フルページのチャットでは、スクロール可能なコンテナをビューポートを満たすflexカラム内のフォームの上に配置します。`converse:install`がスカフォールドするチャットはすでにこのレイアウトを使用しています：

```tsx tab=React
import { promptAttribute } from "@laravel/converse-react";

<div className="flex h-dvh flex-col">
    <div ref={composer.container} className="flex min-h-0 flex-1 flex-col gap-6 overflow-y-auto">
        {messages.map((message) => (
            <div key={message.key} {...(message.role === "user" ? { [promptAttribute]: "" } : {})}>
                {message.content}
            </div>
        ))}

        <div style={composer.spacerStyle} />
    </div>

    <form>{/* ... */}</form>
</div>
```

```vue tab=Vue
<script setup lang="ts">
import { promptAttribute } from "@laravel/converse-vue";
</script>

<template>
    <div class="flex h-dvh flex-col">
        <div :ref="composer.container" class="flex min-h-0 flex-1 flex-col gap-6 overflow-y-auto">
            <div
                v-for="message in messages"
                :key="message.key"
                v-bind="message.role === 'user' ? { [promptAttribute]: '' } : {}"
            >
                {{ message.content }}
            </div>

            <div :style="composer.spacerStyle" />
        </div>

        <form><!-- ... --></form>
    </div>
</template>
```

ヘッダを描画するレイアウト（スターターキットのアプリレイアウトなど）の中では、ビューポート全体ではなくヘッダの下の空間を満たすようカラムのサイズを決めてください。

デフォルトでは、`Chat`は各新しいプロンプトをスクロール可能なコンテナの上端から24ピクセル下に固定します。そのオフセットは、スクロール可能な要素の`scroll-padding-top`で変更してください。`Chat`は各新しいプロンプトごとにそのプロパティを読むため、オフセットはブレークポイントに応答できます：

```tsx tab=React
<div ref={composer.container} className="overflow-y-auto scroll-pt-6 md:scroll-pt-12">
```

```vue tab=Vue
<div :ref="composer.container" class="overflow-y-auto scroll-pt-6 md:scroll-pt-12">
```

`Chat`の`anchorOffset` propにピクセル数を渡すこともできます。これはCSSプロパティを上書きします：

```tsx tab=React
<Chat chat={chat} anchorOffset={48}>
```

```vue tab=Vue
<Chat :chat :anchor-offset="48">
```

`scroll-padding-top`を使う場合も`anchorOffset`を使う場合も、前のメッセージが視界に入らないよう、メッセージ間には少なくともその分以上のギャップを空けてください。上記の`gap-6`ユーティリティはデフォルトの24ピクセルオフセットと一致します。

コンパクトなサイドバーチャットなど、プロンプトのアンカーを完全に無効にするには、`Chat`の`anchorPrompts` propに`false`を渡してください。

<a name="running-web-turns"></a>
### Webターンの実行

`web`コネクションは`config/converse.php`で設定します：

```php
'web' => [
    'driver' => 'web',
    'middleware' => ['web'],
    'guard' => env('CONVERSE_WEB_GUARD'),
    'guests' => env('CONVERSE_WEB_GUESTS', false),
    'transport' => env('CONVERSE_WEB_TRANSPORT', 'stream'),
],
```

デフォルトでは、Converseは各Webターンをキューにディスパッチします。そのため、[キューワーカ](/docs/{{version}}/queues#running-the-queue-worker)が実行されていなければなりません。各ターンは最大`CONVERSE_TURN_TIMEOUT`秒まで実行できます（コネクションごとに`run_timeout`で上書きしない限り）。

> [!WARNING]
> キューコネクションの[`retry_after`](/docs/{{version}}/queues#job-expiration)値はこのタイムアウトより大きくなければなりません。そうでない場合、ユーザーがメッセージを送信したときにConverseは例外を投げます。

アプリケーションが`sync`キュードライバを使用している場合、ConverseはHTTPレスポンスを送信した後にターンを実行します。そのためキューワーカは必要ありません。`php artisan serve`の下ではこれは機能しません。組み込みPHPサーバはレスポンスを早期に終了できないためです。ローカルでは代わりに[Laravel Herd](https://herd.laravel.com)を使用してください。レスポンス後のターンのタイムアウトは強制されません。

<a name="streaming-and-polling"></a>
#### ストリーミングとポーリング

デフォルトでは、ブラウザはサーバ送信イベントストリームで各ターンのイベントを読み、ターン実行中はPHPワーカを開いたままにします。長いターン中にPHPワーカが占有されるのを避けるには、`CONVERSE_WEB_TRANSPORT`でポーリングに切り替えてください：

```ini
CONVERSE_WEB_TRANSPORT=poll
```

ポーリングでは、ブラウザは2秒ごとに（またはコネクションに設定された`poll_interval`秒ごとに）新しいイベントを確認します。そのため、回答はトークンごとのストリーミングではなく短いチャンクで届きます。単一ボットのトランスポートを`routes/bot.php`で設定することもできます。その場合は`poll`または`stream`を使い、任意の間隔（秒）を渡してください：

```php
use App\Ai\Agents\Assistant;
use Laravel\Converse\Facades\Converse;

Converse::agent('assistant', Assistant::class)
    ->connection('web')
    ->poll(5);
```

Converseは各ユーザーがスレッドのストリームをフォローする回数を1分あたり10回までに制限します。これにより、1人の訪問者がストリームを繰り返し開いてワーカを占有することを防ぎます。ポーリングとキャッチアップリクエストはレート制限されません。この制限を調整するには、`AppServiceProvider`の`boot`メソッドで`converse-stream`[レートリミタ](/docs/{{version}}/routing#rate-limiting)を定義してください：

```php
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;

RateLimiter::for('converse-stream', function (Request $request) {
    return $request->boolean('follow', true)
        ? Limit::perMinute(5)->by(($request->user()?->id ?: $request->ip()).'|'.$request->route('thread'))
        : Limit::none();
});
```

リミタはすべてのストリームリクエストで実行されるため、`follow`が`false`のキャッチアップリクエストについては`Limit::none()`を返してください。

<a name="limiting-turns"></a>
#### ターンの制限

すべてのターンはAIプロバイダを呼び出す可能性があるため、Converseは各ユーザーについて、すべてのスレッドにわたってボットあたり1分10ターンに制限します。[ゲスト](#allowing-guests)が新しいセッションを開始してセッションごとのカウンタをリセットできる可能性があるため、Converseは同じIPアドレスを共有するすべてのゲストもボットあたり1分30ターンに上限を設定します。重複やスレッドがロックされている間に送信されたメッセージなどの拒否されたリクエストは、この制限には数えられません。制限をカスタマイズするには、`AppServiceProvider`の`boot`メソッドで`converse-send`[レートリミタ](/docs/{{version}}/routing#rate-limiting)を定義してください：

```php
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;

RateLimiter::for('converse-send', function (Request $request) {
    return Limit::perMinute(30)->by(($request->user()?->id ?: $request->ip()).'|'.$request->route('bot'));
});
```

制限をユーザーとボットでキー付けすることで、各ボットに別々のクォータが与えられます。`web`コネクションでカスタム[`guard`](#identifying-web-users)を使用している場合は、そのガードからユーザーを読んでください（`$request->user('admin')`など）。ターンのレート制限を無効にするには`Limit::none()`を返してください。Converseはターンのレスポンス生成前に制限を確認するため、`converse-send`は`after`制限をサポートしません。

複数の制限を一緒に返すこともできます。たとえば、バーストを止めるための1分あたりの制限と、ユーザーごとのAI支出に上限を設定するための1日あたりの制限を組み合わせます：

```php
RateLimiter::for('converse-send', function (Request $request) {
    $key = ($request->user()?->id ?: $request->ip()).'|'.$request->route('bot');

    return [
        Limit::perMinute(10)->by($key),
        Limit::perDay(200)->by($key),
    ];
});
```

ユーザーが制限を超えると、Converseは`429`で応答します。チャットは[`errorCode`](#handling-errors)を`rate_limited`に設定し、`error`に待機秒数を入力します。`Chat`はそのメッセージを、待機中に送信されたメッセージとともに自動的に再キューし、クールダウンが終わったら送信します。`waitingUntil`は終了タイムスタンプをエポックミリ秒で保持し、`waitingSeconds`は毎秒カウントダウンするため、ライブカウントダウンを表示できます：

```tsx tab=React
{waitingSeconds !== null && <p>Sending again in {waitingSeconds}s.</p>}
```

```vue tab=Vue
<p v-if="waitingSeconds !== null">Sending again in {{ waitingSeconds }}s.</p>
```

Converseは各ユーザーについて、すべてのスレッドにわたってボットあたり同時に実行されるターンを最大3ターンにも上限を設定し、その上限を超えると`429`と`concurrent_turn_limit`エラーコードで応答します。上限は`config/converse.php`の`web`コネクションで`concurrent_turns`を使って変更してください：

```php
'web' => [
    'driver' => 'web',
    // ...
    'concurrent_turns' => 5,
],
```

`concurrent_turns`を`0`に設定すると、同時ターンは無制限になります。Laravelの`throttle`ミドルウェアを`web`コネクションの`middleware`配列に追加しないでください。ストリーム、キャンセル、ファイルダウンロードのリクエストも制限されてしまうためです。

<a name="paginating-messages"></a>
### メッセージのペジネーション

[Inertia](https://inertiajs.com)アプリケーションでは、`Converse::chat`は最新の50件のメッセージをInertiaスクロールpropとしてロードします。ページサイズは`perPage`で変更してください：

```php
'chat' => Converse::chat('assistant')->perPage(20),
```

ユーザーが上にスクロールするにつれて古いメッセージをロードするには、`infiniteScrollProps`をInertiaの`InfiniteScroll`コンポーネントにスプレッドしてください（メッセージのみをその中に入れてください）：

```tsx tab=React
import { InfiniteScroll } from "@inertiajs/react";

<Chat chat={chat}>
    {({ messages, infiniteScrollProps }) => (
        <InfiniteScroll {...infiniteScrollProps!}>
            {messages.map((message) => (
                <article key={message.key}>{message.content}</article>
            ))}
        </InfiniteScroll>
    )}
</Chat>
```

```vue tab=Vue
<script setup lang="ts">
import { InfiniteScroll } from "@inertiajs/vue3";
</script>

<template>
    <Chat :chat v-slot="{ messages, infiniteScrollProps }">
        <InfiniteScroll v-bind="infiniteScrollProps!">
            <article v-for="message in messages" :key="message.key">
                {{ message.content }}
            </article>
        </InfiniteScroll>
    </Chat>
</template>
```

Inertia以外では、`infiniteScrollProps`は`null`であり、チャットpropsには最新のページのメッセージのみが含まれます。`Converse::chat`が返す`ChatProps`オブジェクトは`Arrayable`と`Jsonable`を実装するため、Bladeビューに渡したり、ルートからJSONとして返したりもできます。

<a name="starting-new-threads"></a>
### 新しいスレッドの開始

ユーザーの最新のスレッドを再開する代わりに新しいスレッドを開始するには、`Converse::chat`に`new: true`を渡してください。「New conversation」ボタンを構築するには、`new_conversation`をセッションにフラッシュしてチャットに戻るリダイレクトを行うPOSTルートを追加し、そのセッションフラグを`Converse::chat`に転送してください：

```php
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use Inertia\Inertia;
use Laravel\Converse\Facades\Converse;

Route::get('/chat', function (Request $request) {
    return Inertia::render('Chat', [
        'chat' => Converse::chat('assistant', new: $request->session()->has('new_conversation')),
    ]);
})->middleware('auth')->name('chat');

Route::post('/chat/new', function () {
    return to_route('chat')->with('new_conversation', true);
})->middleware('auth')->name('chat.new');
```

フラッシュされた値は1リクエストだけ持続するため、リダイレクトで新しいスレッドが1つ開かれます。ユーザーがそのスレッドでメッセージを送信したら、ページの再ロードでその新しいスレッドが再開されます。

Inertiaページでは、ボタンをInertiaの`Form`コンポーネントでラップし、送信時に`chat.messages`をリセットしてください。そうしないと、`InfiniteScroll`が同一ページ訪問間でスクロール状態を保持し、前のスレッドの古いメッセージを表示します：

```tsx tab=React
import { Form } from "@inertiajs/react";

<Form action="/chat/new" method="post" options={{ reset: ["chat.messages"] }}>
    <button type="submit">New conversation</button>
</Form>
```

```vue tab=Vue
<script setup lang="ts">
import { Form } from "@inertiajs/vue3";
</script>

<template>
    <Form action="/chat/new" method="post" :options="{ reset: ['chat.messages'] }">
        <button type="submit">New conversation</button>
    </Form>
</template>
```

<a name="sending-messages-from-the-browser"></a>
### ブラウザからのメッセージ送信

`composer`を使う以外にも、チャットの`send`関数でプログラムからメッセージを送信できます。デフォルトでは、ターン実行中に送信されたメッセージはそのターンが終わるまでブラウザで待機します。`queued`は保留中のメッセージを公開し、ページの再ロードではブラウザメモリにのみ存在するため破棄されます。

ターン中のメッセージの動作は、`Chat`の`queue` propで制御してください：

<div class="content-list" markdown="1">

- `queue`：現在のターンが終わるまでメッセージを保持します。これがデフォルトです。
- `drop`：メッセージを破棄します。
- `interrupt`：現在のターンを停止し、新しいメッセージを送信します。

</div>

たとえば、ユーザーが新しいメッセージを送信するたびに進行中の返信を中断するには、次のようにしてください：

```tsx tab=React
<Chat chat={chat} queue="interrupt">
```

```vue tab=Vue
<Chat :chat queue="interrupt">
```

`send`はメッセージが破棄されたときに`false`に解決します。中断されたターンは次のストリーミングイベントで停止しますが、AIプロバイダからはすでに生成されたトークンに対する課金が引き続き行われます。

ユーザーが手作業で返信を停止できるようにするには、`cancel`を呼び出してください。すでにストリーミングされた部分的な回答は画面に表示されたままになります。

Webチャットはターン実行中にのみサーバから更新を読み取るため、別のブラウザタブやデバイスから送信されたメッセージは通常、次の送信または再ロードで表示されます。更新を早めに取得するには、`Chat`へのrefを通して`sync`を呼び出してください（[ブロードキャストイベント](/docs/{{version}}/broadcasting)が届いたときなど）：

```tsx tab=React
import { Chat, type ChatPayload, type ChatRef } from "@laravel/converse-react";
import { useRef } from "react";

export default function ChatPage({ chat }: { chat: ChatPayload }) {
    const conversation = useRef<ChatRef>(null);

    function onThreadChanged() {
        conversation.current?.sync();
    }

    return <Chat chat={chat} ref={conversation}>{/* ... */}</Chat>;
}
```

```vue tab=Vue
<script setup lang="ts">
import { Chat, type ChatPayload } from "@laravel/converse-vue";
import { useTemplateRef } from "vue";

defineProps<{ chat: ChatPayload }>();

const conversation = useTemplateRef("conversation");

function onThreadChanged() {
    conversation.value?.sync();
}
</script>

<template>
    <Chat ref="conversation" :chat>
        <!-- ... -->
    </Chat>
</template>
```

Converseはターン開始時と完了時に`WebTurnAccepted`と`WebTurnFinished`をディスパッチします。両イベントとも`thread`と`owner`を公開するため、`sync`がスレッドストリームから新しいイベントを直接取得することから、ペイロードなしで所有者のプライベートチャネルに軽量なpingをブロードキャストできます：

```php
use App\Models\User;
use Illuminate\Support\Facades\Broadcast;
use Illuminate\Support\Facades\Event;
use Laravel\Converse\Events\WebTurnAccepted;
use Laravel\Converse\Events\WebTurnFinished;

Event::listen(function (WebTurnAccepted|WebTurnFinished $event) {
    $owner = $event->owner();

    if ($owner instanceof User) {
        Broadcast::private("App.Models.User.{$owner->id}")->as('ChatUpdated')->send();
    }
});
```

ページ上でLaravel Echoを使って`.ChatUpdated`をリッスンし、`onThreadChanged`を呼び出してください。`$event->owner()`はゲストについて`null`を返すため、この例はサインイン済みユーザーにのみブロードキャストします。

`WebTurnAccepted`では、`isFirstTurn()`は真新しいスレッドの最初のメッセージについて`true`を返します。これは会話のサイドバーリストを更新したい場合に便利です。

<a name="sending-files-from-the-browser"></a>
### ブラウザからのファイル送信

コンポーザーはメッセージの下書きと一緒にファイルを添付できます。ユーザーがファイルを選択または貼り付けしたときに`composer.addFiles`を、`composer.removeFile`を切り離すために、保留中の添付ファイルを描画するために`composer.files`を読んでください。コンポーザーを送信すると、添付ファイルが下書きと一緒に送信されます：

```tsx tab=React
<form
    onSubmit={(event) => {
        event.preventDefault();
        composer.submit();
    }}
>
    <input
        type="file"
        multiple
        accept={composer.accept}
        onChange={(event) => {
            composer.addFiles(event.target.files ?? []);
            event.target.value = "";
        }}
    />

    {composer.files.map((file, index) => (
        <button
            key={`${file.name}-${index}`}
            type="button"
            onClick={() => composer.removeFile(file)}
        >
            Remove {file.name}
        </button>
    ))}

    <input
        value={composer.draft}
        onChange={(event) => composer.setDraft(event.target.value)}
    />

    <button type="submit">Send</button>
</form>
```

```vue tab=Vue
<script setup lang="ts">
function pickedFiles(event: Event): File[] {
    const input = event.target as HTMLInputElement;
    const files = Array.from(input.files ?? []);

    input.value = "";

    return files;
}
</script>

<template>
    <form @submit.prevent="composer.submit()">
        <input
            type="file"
            multiple
            :accept="composer.accept"
            @change="composer.addFiles(pickedFiles($event))"
        />

        <button
            v-for="(file, index) in composer.files"
            :key="`${file.name}-${index}`"
            type="button"
            @click="composer.removeFile(file)"
        >
            Remove {{ file.name }}
        </button>

        <input v-model="composer.draft" />

        <button type="submit">Send</button>
    </form>
</template>
```

各選択後にファイルinputをクリアすることで、ユーザーは同じファイルを再度選択できます。

`composer.accept`はファイルinputの`accept`属性に許可されたMIMEタイプを提供します。コンポーザーはファイルが追加されるにつれて[添付ファイルの制限](#attachments)に対してもファイル検証を行い、アップロード前に無効なファイルを捕捉します。拒否されたファイルとその理由は`composer.rejectedFiles`に一覧されます：

```tsx tab=React
{composer.rejectedFiles.map(({ file, reason }, index) => (
    <p key={`${file.name}-${index}`}>
        {file.name}: {reason}
    </p>
))}
```

```vue tab=Vue
<p
    v-for="({ file, reason }, index) in composer.rejectedFiles"
    :key="`${file.name}-${index}`"
>
    {{ file.name }}: {{ reason }}
</p>
```

ブラウザはファイル名だけからMIMEタイプを推測するため、コンポーザーはテキストファイルやMIMEタイプが報告されていないファイルをサーバに通します。サーバ側ではConverseがファイル内容を検査します。

`send`にファイルを直接渡すこともでき、メッセージにテキストなしでファイルを含めることもできます：

```ts
send("Here is the receipt.", { files: [file] });
```

添付ファイルは送信直後にユーザーのメッセージ上に`file`パートとして即座に表示されます。その`url`プロパティは、新しく送信されたファイルについてはブラウザオブジェクトURLを、保存されたファイルについては署名済みダウンロードURLを保持します。署名済みURLはスレッドの所有者のみにアクセス可能であり、デフォルトでは1日後に（または`config/converse.php`の`attachments`配列で`url_ttl`秒後に）期限切れになります。ブラウザは画像、音声、動画をインライン表示し、その他のファイルタイプはダウンロードします。

Converseは[他のプラットフォームからの添付ファイル](#attachments)と並行して、ブラウザアップロードを添付ファイルディスクに保存します。ハンドラは`$message->attachments()`で読み取り、[エージェント](#ai-agents)はプロンプト添付ファイルとして受け取ります。キューワーカが各ファイルを書き込み、Webサーバがそれをブラウザに提供し戻すため、別々のサーバで実行される場合は[S3などのオブジェクトストレージ](#database-and-cache)を設定してください。

サーバも[添付ファイルの制限](#attachments)を強制し、無効なアップロードを`422`レスポンスで拒否します。`validationErrors`は`files.0`、`files.1`などの下にファイルごとのエラーを、`files`の下にファイル数の超過などのアップロード全体のエラーを一覧します。通常のメッセージのみがファイルを持つことができるため、[承認レスポンス](#approving-tools-in-the-browser)やスラッシュコマンドへのファイル添付も`422`レスポンスで検証に失敗します。

ブラウザはファイル付きメッセージをマルチパートリクエストとして送信します。PHPは`upload_max_filesize`より大きいファイルを破棄し、PHPの`post_max_size`と、Nginxの`client_max_body_size`などのWebサーバのボディ制限は、過大なリクエストを`413`で拒否します。それらのサーバ制限が、`config/converse.php`で許可する最大ファイルサイズとメッセージサイズ以上であることを確認してください。

<a name="approving-tools-in-the-browser"></a>
### ブラウザでのツールの承認

エージェントが[ツールの承認](#tool-approvals)のために一時停止すると、そのメッセージステータスは`awaiting_approval`になり、`message.approvals`が待機中のすべてのツール呼び出しを一覧します。そのメッセージ上に保留中の承認を描画し、**Approve**ボタンと**Reject**ボタンを`approve`と`reject`に配線してください：

```tsx tab=React
<Chat chat={chat}>
    {({ messages, can, approve, reject, streaming }) =>
        messages.map((message) => (
            <article key={message.key}>
                <p>{message.content}</p>

                {can.approve &&
                    message.approvals.map((approval) => (
                        <div key={approval.id}>
                            <p>{approval.tool}</p>
                            {approval.reason && <p>{approval.reason}</p>}

                            <button disabled={streaming} onClick={() => approve(approval.id)}>
                                Approve
                            </button>

                            <button disabled={streaming} onClick={() => reject(approval.id)}>
                                Reject
                            </button>
                        </div>
                    ))}
            </article>
        ))
    }
</Chat>
```

```vue tab=Vue
<Chat :chat v-slot="{ messages, can, approve, reject, streaming }">
    <article v-for="message in messages" :key="message.key">
        <p>{{ message.content }}</p>

        <template v-if="can.approve">
            <div v-for="approval in message.approvals" :key="approval.id">
                <p>{{ approval.tool }}</p>
                <p v-if="approval.reason">{{ approval.reason }}</p>

                <button :disabled="streaming" @click="approve(approval.id)">Approve</button>
                <button :disabled="streaming" @click="reject(approval.id)">Reject</button>
            </div>
        </template>
    </article>
</Chat>
```

ハンドラボットはツールの承認のために一時停止することは決してないため、ハンドラボットでは`can.approve`は`false`です。

チャットの`pendingApprovals`値も、最新の保留中メッセージ上の承認を公開します。そのため、トランスクリプトの外（メッセージフォームの上など）に承認プロンプトを描画できます。

ターンが複数のツール呼び出しで一度に一時停止した場合、`approve`と`reject`は各決定を承認IDでキー付けされた`decisions`に収集し、すべてのツール呼び出しに回答がある時点で全決定を一緒に送信します。`decisions`を使って、ユーザーがすでに回答した項目を表示してください：

```tsx tab=React
{decisions[approval.id] && <p>Waiting for the other approvals...</p>}
```

```vue tab=Vue
<p v-if="decisions[approval.id]">Waiting for the other approvals...</p>
```

すべての決定を1回の呼び出しで送信するには、承認IDのマップを`respond`に渡してください：

```ts
await respond({
    "call-1": { action: "approve" },
    "call-2": { action: "reject" },
});
```

Webターンが承認のために一時停止したときにConverseは`WebApprovalRequested`を、ブラウザが決定を送信したときに`WebApprovalResolved`をディスパッチします。両イベントとも`thread`と`approvals`を公開し、`WebApprovalResolved`には特定の承認の決定を検査するための`decisionFor`が提供されます。

<a name="reacting-to-the-chat"></a>
### チャットへのリアクション

`Chat`の`onToolResult`コールバックは、ツール呼び出しが結果を返すと直ちに起動します。エージェントのツールがアプリケーションデータを変更した場合は、`onToolResult`を使って影響を受けるInertia propsを更新してください：

```tsx tab=React
<Chat chat={chat} onToolResult={() => router.reload({ only: ["todos"] })}>
```

```vue tab=Vue
<Chat :chat :on-tool-result="() => router.reload({ only: ['todos'] })">
```

コールバックは、`toolName`、`input`、`output`、`errorText`、`state`（`complete`、`error`、`denied`のいずれか）を持つツール呼び出しパートを受け取ります。[承認](#approving-tools-in-the-browser)が必要なツールについては、ユーザーが承認を解決した後に`onToolResult`が実行されます。

`onFinish`コールバックは各ターン終了時のボットのメッセージを受け取ります。承認のための一時停止も現在のターンを終了させるため、`message.status`が`awaiting_approval`になる場合があります：

```tsx tab=React
<Chat chat={chat} onFinish={(message) => console.log(message.content)}>
```

```vue tab=Vue
<Chat :chat :on-finish="(message) => console.log(message.content)">
```

両コールバックとも、別のタブやデバイスから送信されたターンについてもチャットがそれらを読み取ったときに起動します（[`sync`](#sending-messages-from-the-browser)を呼び出した後など）。イベントが[プルーニング](#pruning-threads)された後にタブが再接続した場合は、どちらのコールバックも呼び出すことなく、保存済みトランスクリプトからチャットが追い付きます。

より低レベルの連携については、`onEvent`がすべての生AG-UIイベントをストリーミングされるまま受け取ります。

<a name="handling-errors"></a>
### エラーの処理

リクエストが失敗すると、ユーザーのメッセージは画面に残り、`error`はエラーメッセージを保持します。再試行するには`retry`を、閉じるには`clearError`を呼び出してください。ハンドラボットは失敗したターンをリプレイしないため、再試行ボタンを描画する前に`can.retry`を確認してください：

```tsx tab=React
<Chat chat={chat}>
    {({ messages, composer, error, can, retry, clearError }) => (
        <>
            {/* ... */}

            {error && (
                <div>
                    <p>{error}</p>

                    {can.retry && <button onClick={() => retry()}>Retry</button>}

                    <button onClick={() => clearError()}>Dismiss</button>
                </div>
            )}
        </>
    )}
</Chat>
```

```vue tab=Vue
<Chat :chat v-slot="{ messages, composer, error, can, retry, clearError }">
    <!-- ... -->

    <div v-if="error">
        <p>{{ error }}</p>

        <button v-if="can.retry" @click="retry()">Retry</button>

        <button @click="clearError()">Dismiss</button>
    </div>
</Chat>
```

`error`と並行して、`errorCode`は機械可読なコードを提供します（ユーザーがもはや保留中ではない承認に回答したときの`approval_mismatch`など）。サーバが（[添付ファイルの制限](#attachments)を超えるアップロードなど）`422`でリクエストを拒否した場合、`validationErrors`はフィールド名でキー付けされたエラーを保持します。`clearError`を呼び出すと3つの値すべてがリセットされます。

リクエスト失敗時に副作用を実行するには、`Chat`に`onError`コールバックを渡してください：

```tsx tab=React
<Chat chat={chat} onError={(error) => console.error(error)}>
```

```vue tab=Vue
<Chat :chat :on-error="(error) => console.error(error)">
```

<a name="identifying-web-users"></a>
### Webユーザーの識別

デフォルトでは、Converseは各Webチャットをアプリケーションのデフォルト認証ガードにサインインしているユーザーと関連付けます。別のガード（管理パネルガードなど）を使用するには、`config/converse.php`の`web`コネクションに`guard`を設定し、一致するミドルウェア（`auth:admin`など）でチャットページルートを保護してください：

```php
'guard' => 'admin',
```

Webチャットを`User`モデルではなく（`TeamMember`など）別のものにスコープする場合は、`AppServiceProvider`の`boot`メソッドで`Converse::resolveUsersUsing`にクロージャを登録してください。そのクロージャは受信`Request`とWebコネクション名を受け取ります：

```php
use App\Models\TeamMember;
use Illuminate\Http\Request;
use Laravel\Converse\Facades\Converse;

/**
 * Bootstrap any application services.
 */
public function boot(): void
{
    Converse::resolveUsersUsing(function (Request $request, string $connection): ?TeamMember {
        return $request->user()?->currentTeamMember;
    });
}
```

リゾルバはEloquentモデルまたは`id`プロパティを持つオブジェクトを返さなければならず、現在のリクエストがチャットとして認証されている参加者のみを返すべきです。リゾルバが登録されると、Converseはコネクションの`guard`オプションを無視します。そのため、クロージャ内では必要なガードからユーザーを読んでください（`$request->user('admin')`など）。

リゾルバは`--user`付きの[ターミナルチャット](#chatting-from-the-terminal)中にも実行されます。その場合、Converseはターミナルコネクション名と、その`user`メソッドがそのガードからロードしたユーザーを返すリクエストを渡します。

`web`コネクションでは、すべてのボットイベントの`user`メソッドは解決済みモデルのキーと`name`属性から構築された`Laravel\Converse\User`を返します。そのフィールドをカスタマイズするには、`User`モデル上、またはリゾルバが返すモデル上に`toConverseUser`を定義してください：

```php
use Laravel\Converse\User as ConverseUser;

/**
 * Get the Converse representation of the user.
 */
public function toConverseUser(): ConverseUser
{
    return new ConverseUser(
        id: (string) $this->getKey(),
        name: $this->name,
        username: $this->email,
    );
}
```

<a name="allowing-guests"></a>
### ゲストの許可

デフォルトでは、Converseはサインインしていない訪問者からのWebチャットリクエストをブロックします。`web`コネクションでゲストを許可するには、`config/converse.php`で`guests`を`true`に設定するか、`.env`に`CONVERSE_WEB_GUESTS=true`を設定してください：

```php
'guests' => true,
```

ゲストチャットは任意の訪問者のためにエージェントを実行するため、Converseは自動的に[`converse-send`レートリミタ](#limiting-turns)を適用します（セッションあたり1分10ターン、IPアドレスあたり1分30ターン）。その制限は`converse-send`で厳しくでき、またはコネクションで`concurrent_turns`を下げられます。

ゲストがページをロードできるよう、チャットページルートから`auth`ミドルウェアと`verified`ミドルウェアを削除してください。Converseは各ゲストのスレッドをそのセッションにスコープし、すべてのボットイベントの`user`メソッドは匿名ユーザーを返します。

コネクション全体を開かずに単一ボットについてゲストを許可するには、`routes/bot.php`で`allowGuests`を呼び出してください。これはコネクションの`guests`オプションよりも優先されます：

```php
use App\Ai\Agents\SalesAgent;
use Laravel\Converse\Facades\Converse;

Converse::agent('sales', SalesAgent::class)
    ->connection('web')
    ->allowGuests();
```

コネクションがゲストを許可している場合でも特定ボットでゲストをブロックするには、`false`を渡してください：

```php
use App\Ai\Agents\BillingAgent;
use Laravel\Converse\Facades\Converse;

Converse::agent('billing', BillingAgent::class)
    ->connection('web')
    ->allowGuests(false);
```

各Webコネクションは別々のルートとオプションを登録するため、同時ターン数を少なくするなど、より厳しい制限を持つ専用の`guest`コネクションを定義することもできます。サインイン済みユーザーは`web`に留まります：

```php
'guest' => [
    'driver' => 'web',
    'middleware' => ['web'],
    'guests' => true,
    'concurrent_turns' => 1,
],
```

`routes/bot.php`で両コネクションにボットを登録し、公開ページでは`Converse::chat`に`connection: 'guest'`を渡してください：

```php
Converse::agent('sales', SalesAgent::class)
    ->connection('web', 'guest');
```

```php
'chat' => Converse::chat('sales', connection: 'guest'),
```

<a name="building-your-own-chat"></a>
### 独自のチャットの構築

`Chat`コンポーネントはWebチャットを描画する推奨方法です。内部では、Reactの`useChat`フックとVueのコンポーサブルをラップしており、マークアップを描画せずに同じチャット状態とアクションを公開します。コンポーネント構造を完全に制御したい場合は`useChat`を直接呼び出し、コンポーザーと[トランスクリプトのスクロール](#scrolling-the-transcript)を自分で配線してください：

```tsx tab=React
import { useChat, type ChatPayload } from "@laravel/converse-react";

export default function ChatPage({ chat }: { chat: ChatPayload }) {
    const { messages, send, status } = useChat(chat);

    // ...
}
```

```vue tab=Vue
<script setup lang="ts">
import { useChat, type ChatPayload } from "@laravel/converse-vue";

const props = defineProps<{ chat: ChatPayload }>();

const { messages, send, status } = useChat(() => props.chat);
</script>
```

Vueでは、チャットペイロードをゲッターとして渡してください。部分的なInertiaリロードや古いメッセージページでもトランスクリプトがリアクティブに更新されます。`useChat`が受け付けるすべてのオプションを探索するには、[ReactパッケージREADME](https://github.com/laravel/converse/tree/1.x/packages/react#readme)または[VueパッケージREADME](https://github.com/laravel/converse/tree/1.x/packages/vue#readme)をご確認ください。

<a name="custom-drivers"></a>
## カスタムドライバ

別のチャットプラットフォームを連携するには、`AppServiceProvider`の`boot`メソッドで`Converse::extend`を使ってカスタムドライバを登録してください：

```php
use App\Bots\Drivers\DiscordDriver;
use Laravel\Converse\Facades\Converse;

/**
 * Bootstrap any application services.
 */
public function boot(): void
{
    Converse::extend('discord', fn ($app, array $config) => new DiscordDriver($config));
}
```

次に、そのドライバを使うコネクションを`config/converse.php`で設定してください：

```php
'connections' => [
    'discord' => [
        'driver' => 'discord',
        'bot_token' => env('DISCORD_BOT_TOKEN'),
    ],
],
```

`Laravel\Converse\Drivers\Driver`を継承し、受信Webフックペイロードをボットイベントに変換する`events`と、`sendMessage`を実装してください。Webフックを受け付けるには、`ReceivesWebhooks`も実装し、`verify`でリクエストの真正性を検証してください：

```php
<?php

namespace App\Bots\Drivers;

use Illuminate\Http\Request;
use Laravel\Converse\Cards\Card;
use Laravel\Converse\Contracts\Drivers\ReceivesWebhooks;
use Laravel\Converse\Drivers\Driver;
use Laravel\Converse\Markdown;
use Laravel\Converse\SentMessage;
use Laravel\Converse\Thread;

class DiscordDriver extends Driver implements ReceivesWebhooks
{
    /**
     * Determine if the incoming webhook is authentic.
     */
    public function verify(Request $request): bool
    {
        // ...
    }

    /**
     * Convert the webhook payload into bot events.
     */
    public function events(array $payload): iterable
    {
        // ...
    }

    /**
     * Send a message to the given thread.
     */
    public function sendMessage(Thread $thread, Card|Markdown|string $content): SentMessage
    {
        // ...
    }
}
```

ドライバのコネクション設定は`$this->config`で利用できます。

`events`では、受信メッセージごとに1つのボットイベントをyieldしてください。Converseが重複Webフックを排除できるよう、プラットフォームのメッセージIDを`withId`で、イベントIDを`withEventId`で付与してください。また、ボット自体が送信したメッセージについては`User`に`isSelf: true`を渡して、Converseがそれらを無視するようにしてください：

```php
use DateTimeImmutable;
use Laravel\Converse\BotEvents\Message;
use Laravel\Converse\Thread;
use Laravel\Converse\User;

/**
 * Convert the webhook payload into bot events.
 */
public function events(array $payload): iterable
{
    $author = $payload['author'];

    yield Message::make(
        new Thread($this->connection(), $payload['channel_id']),
        $payload['content'],
        new User($author['id'], name: $author['username'], isSelf: $author['id'] === $this->config['bot_id']),
        new DateTimeImmutable($payload['timestamp']),
    )->withId($payload['id'])->withEventId($payload['event_id']);
}
```

プラットフォームがサポートするすべての機能について、`Laravel\Converse\Contracts\Drivers`の対応するインターフェイスを実装してください。各インターフェイスは対応する[ケイパビリティ](#capabilities)を有効にします（例：`SupportsEditMessages`は`Capability::EditMessage`を有効化）。追加の2つのインターフェイスはWebフックとエージェントの動作をカスタマイズします：

<div class="content-list" markdown="1">

- `SupportsCreateInlineResponses`：そのようなプラットフォーム検証チャレンジなど、即時HTTPレスポンスを必要とするWebフックについて、`createInlineResponse`から即時HTTPレスポンスを返します。
- `SuppliesAgentHistory`：エージェントがすでに保存済み会話など別の場所からメッセージ履歴を受け取っていることをConverseに伝えます。これにより、Converseは`ListMessages`ツールを登録しません。

</div>

`php artisan converse:setup`がプラットフォームを対話的に設定できるよう、`ProvidesSetup`も実装できます。その`setup`メソッドは`Laravel\Converse\Setup`ヘルパを受け取り、認証情報を収集するために[Laravel Prompts](/docs/{{version}}/prompts)を使用できます：

```php
use Laravel\Converse\Setup;

use function Laravel\Prompts\password;

/**
 * Connect the platform to the bot.
 */
public function setup(Setup $setup): void
{
    $token = password('Bot token', required: true);

    $setup->writeEnvironment([
        'bot_token' => $token,
        'webhook_secret' => $setup->webhookSecret(),
    ]);

    // Register $setup->webhookUrl() with the platform using $token...
}
```

`$setup->webhookUrl()`はアプリケーションの公開URLを尋ね、ボットのWebフックURLを返します。`$setup->webhookSecret()`は設定済みシークレットを返すか、新しいランダムシークレットを生成します。`$setup->writeEnvironment()`は、変更された各値をコネクションとキー名（`DISCORD_BOT_TOKEN`など）を使って`.env`に書き込み、実行時設定配列を更新します。ただし、現在のドライバインスタンスは元の`$this->config`を保持します。

<a name="pruning-threads"></a>
## スレッドのプルーニング

ConverseはスレッドとWebチャットイベントを`CONVERSE_STORAGE_RETENTION`日間保持します（デフォルト60日）。アクティブなサブスクリプションがなく、その日数だけアクティビティがないスレッドは、そのメッセージと保存済み添付ファイルとともにプルーニング対象になります。ConverseはAI SDKが保存する別の会話をプルーニングしません。

`Thread`と`ThreadEvent`は[プルーニング可能なEloquentモデル](/docs/{{version}}/eloquent#pruning-models)です。`model:prune`は`app/Models`の下のモデルしか発見しないため、`routes/console.php`でプルーニングをスケジュールする際は、Converseのモデルを明示的に渡してください。アプリケーションが[Webチャット](#web-chat)を使用しない場合は、`Thread::class`のみを渡してください：

```php
use Illuminate\Support\Facades\Schedule;
use Laravel\Converse\Models\Thread;
use Laravel\Converse\Models\ThreadEvent;

Schedule::command('model:prune', [
    '--model' => [ThreadEvent::class, Thread::class],
])->daily();
```

<a name="testing"></a>
## テスト

テストスイートでは、ボットが実際のSlack APIやTelegram APIを叩くことは望ましくありません。`Converse::fake()`を呼び出して送信メッセージをメモリに捕捉し、`Converse::incoming()`で受信イベントをディスパッチし、フェイクに対してアサートしてください。

Converseは受信メッセージをデータベースに永続化し、ターンをキューで実行するため、テストでは`RefreshDatabase`と`sync`キュードライバを使用してください：

```php tab=Pest
use Laravel\Converse\BotEvents\Message;
use Laravel\Converse\Facades\Converse;
use Laravel\Converse\Thread;
use Laravel\Converse\User;

test('the bot replies to a mention', function () {
    $fake = Converse::fake();

    Converse::incoming('deploy', Message::make(
        new Thread('slack', 'C0123456789'),
        'Hello @deploy',
        new User('U0000001', name: 'Jane'),
        now()->toDateTimeImmutable(),
    )->withMention());

    $fake->assertSent('Hello, Jane!');
});
```

```php tab=PHPUnit
use Laravel\Converse\BotEvents\Message;
use Laravel\Converse\Facades\Converse;
use Laravel\Converse\Thread;
use Laravel\Converse\User;

public function test_the_bot_replies_to_a_mention(): void
{
    $fake = Converse::fake();

    Converse::incoming('deploy', Message::make(
        new Thread('slack', 'C0123456789'),
        'Hello @deploy',
        new User('U0000001', name: 'Jane'),
        now()->toDateTimeImmutable(),
    )->withMention());

    $fake->assertSent('Hello, Jane!');
}
```

ボットはすでにイベントのコネクションに登録されていなければなりません。文字列アサーションは与えられたテキストを含む記録されたメッセージに一致し、カードはフォールバックテキストに対して一致し、添付ファイルはキャプションがない場合はファイル名に対して一致し、一時メッセージは送信済みメッセージとして記録されます。フェイクは次のアサーションを提供します：

```php
use Laravel\Converse\Enums\Emoji;

// Assert a message was sent...
$fake->assertSent('Hello, Jane!');
$fake->assertSentCount(1);
$fake->assertNothingSent();

// Assert a message was edited or deleted...
$fake->assertEdited('approved');
$fake->assertDeleted();

// Assert a reaction was added or removed...
$fake->assertReactionAdded(Emoji::Eyes);
$fake->assertReactionRemoved(Emoji::Eyes);

// Assert an attachment or a direct message was sent...
$fake->assertAttachmentSent();
$fake->assertDirectMessageSent('slack', 'U0000001');

// Assert a typing indicator status was shown...
$fake->assertStatus('Searching the docs...');

// Assert a tool approval was requested or resolved...
$fake->assertApprovalRequested();
$fake->assertApprovalRequested('SendMessage');
$fake->assertApprovalResolved(approved: true);
```

ほとんどのアサーションには否定形の対応物もあります（`assertNotSent`、`assertNotEdited`、`assertNotDeleted`、`assertReactionNotAdded`、`assertAttachmentNotSent`、`assertNoApprovalRequested`など）。

より細かいアサーションについては、`assertSent`、`assertNotSent`、`assertEdited`、`assertNotEdited`、`assertAttachmentSent`、`assertAttachmentNotSent`、`assertDirectMessageSent`にクロージャを渡してください。そのクロージャは、文字列、`Markdown`、`Card`の場合があるメッセージコンテンツと、対象の`Thread`を受け取ります：

```php
use Laravel\Converse\Cards\Card;
use Laravel\Converse\Thread;

$fake->assertSent(function (mixed $content, Thread $thread) {
    return $content instanceof Card && $thread->channel()->id() === 'C0123456789';
});
```

AIプロバイダを呼び出さずにエージェントボットをテストするには、イベントを送信する前に[エージェントをフェイクする](/docs/{{version}}/ai-sdk#testing-agents)してください：

```php
use App\Ai\Agents\SupportAgent;
use Laravel\Converse\BotEvents\Message;
use Laravel\Converse\Facades\Converse;
use Laravel\Converse\Thread;
use Laravel\Converse\User;

SupportAgent::fake(['Hello, Jane!']);

$fake = Converse::fake();

Converse::incoming('support', Message::make(
    new Thread('slack', 'C0123456789'),
    'Hello @support',
    new User('U0000001', name: 'Jane'),
    now()->toDateTimeImmutable(),
)->withMention());

$fake->assertSent('Hello, Jane!');
```

ボタンクリックをテストするには、`HandlesActions`を実装するハンドラを持つボットに`Action`イベントを送信してください（[エージェントとハンドラの組み合わせ例](#combining-agents-and-handlers)の`SupportBot`など）：

```php
use Laravel\Converse\BotEvents\Action;
use Laravel\Converse\Facades\Converse;
use Laravel\Converse\Thread;
use Laravel\Converse\User;

Converse::incoming('support', new Action(
    new Thread('slack', 'C0123456789'),
    'approve-refund',
    new User('U0000001', name: 'Jane'),
    value: '1042',
    messageId: '1712345678.000100',
));

$fake->assertEdited('approved');
```

エージェントのツールがユーザー検索や添付ファイルのダウンロードを行う場合、`withUsers`と`withAttachmentContents`でフェイクにシードしてください。`withUsers`と`withChannels`は、[スケジュールされたターン](#scheduled-turns)が解決する`@user`宛先と`#channel`宛先も供給します：

```php
use Laravel\Converse\Channel;
use Laravel\Converse\Facades\Converse;
use Laravel\Converse\User;

$fake = Converse::fake()
    ->withUsers(new User('U0000001', name: 'Jane', username: 'jane'))
    ->withChannels(new Channel('C0123456789', '#support'))
    ->withAttachmentContents('F0000001', 'Invoice contents');
```

<a name="testing-web-chats"></a>
### Webチャットのテスト

[Webチャット](#web-chat)はHTTPでメッセージを受け取るため、認証済みユーザーとしてボットの`web`ルートに投稿し、結果のメッセージを`Converse::chat`から読むことでテストしてください：

```php tab=Pest
use App\Ai\Agents\Assistant;
use App\Models\User;
use Laravel\Converse\Facades\Converse;

test('the assistant answers in the web chat', function () {
    Assistant::fake(['Hello, Jane!']);

    $this->actingAs(User::factory()->create());

    $this->postJson('/converse/assistant/web', [
        'messages' => [['id' => 'message-1', 'role' => 'user', 'content' => 'Hello']],
    ])->assertAccepted();

    $messages = collect(Converse::chat('assistant')->toArray()['messages']);

    expect($messages->firstWhere('role', 'assistant')['content'])->toBe('Hello, Jane!');
});
```

```php tab=PHPUnit
use App\Ai\Agents\Assistant;
use App\Models\User;
use Laravel\Converse\Facades\Converse;

public function test_the_assistant_answers_in_the_web_chat(): void
{
    Assistant::fake(['Hello, Jane!']);

    $this->actingAs(User::factory()->create());

    $this->postJson('/converse/assistant/web', [
        'messages' => [['id' => 'message-1', 'role' => 'user', 'content' => 'Hello']],
    ])->assertAccepted();

    $messages = collect(Converse::chat('assistant')->toArray()['messages']);

    $this->assertSame('Hello, Jane!', $messages->firstWhere('role', 'assistant')['content']);
}
```

`sync`キュードライバでは、ターンがHTTPリクエストが戻る前に完了します。
