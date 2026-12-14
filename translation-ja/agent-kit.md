# Agent Kit

- [イントロダクション](#introduction)
- [アプリケーションの作成](#creating-an-application)
    - [AIプロバイダの設定](#configuring-your-ai-provider)
    - [アプリケーション構成](#application-structure)
- [最初のエージェントの構築](#building-your-first-agent)
    - [指示の作成](#writing-the-instructions)
    - [エージェントにツールを与える](#giving-the-agent-a-tool)
    - [ボットの登録](#registering-the-bot)
    - [エージェントとのチャット](#chatting-with-the-agent)
    - [エージェントの評価](#evaluating-the-agent)
    - [エージェントのデプロイ](#deploying-the-agent)
    - [Slackへのエージェントの接続](#connecting-the-agent-to-slack)
- [次のステップ](#next-steps)

<a name="introduction"></a>
## イントロダクション

[Agent Kit](https://github.com/laravel/agent-kit)は、Slack、Telegram、GitHub、Microsoft Teamsでチームと一緒に動作するAIエージェントを構築するためのLaravelスターターキットです。エージェントとツールを作成するための[Laravel AI SDK](/docs/{{version}}/ai-sdk)、チャットプラットフォームに接続するための[Laravel Converse](/docs/{{version}}/converse)、外部のMCPサーバ上のツールを呼び出すための[Laravel MCP](/docs/{{version}}/mcp)を組み合わせています。会話メモリ、Webhookルーティング、キュー処理はすでに設定されているため、エージェントの機能に集中できます。

Agent KitにはWebフロントエンドやユーザー認証は含まれていません。ユーザーにアプリケーション自体のページでエージェントとチャットさせたい場合は、Laravelのフルスタック[スターターキット](/docs/{{version}}/starter-kits)から始めて、代わりにConverseの[Webチャットガイド](/docs/{{version}}/converse#web-chat)に従ってください。

<a name="creating-an-application"></a>
## アプリケーションの作成

Agent KitにはPHP 8.4以上が必要です。Composerの`create-project`コマンドを使用して、新しいアプリケーションを作成してください:

```shell
composer create-project laravel/agent-kit my-agent
```

このコマンドにより、アプリケーションの依存関係がインストールされ、`.env`ファイルとSQLiteデータベースが作成され、アプリケーションキーが生成され、データベースマイグレーションが実行されます。次に[Laravel Boost](/docs/{{version}}/boost)インストーラが実行され、Claude CodeやCursorなどの使用するコーディングエージェントを尋ね、AI SDK、Converse、Agent Kitのガイドラインを設定します。

<a name="configuring-your-ai-provider"></a>
### AIプロバイダの設定

新しいアプリケーションではデフォルトでOpenAIを使用します。`.env`にOpenAI APIキーを追加してください:

```ini
OPENAI_API_KEY=sk-your-key
```

AI SDKが[サポートするプロバイダ](/docs/{{version}}/ai-sdk#provider-support)ならどれでも使用できます。例えば、Anthropicを使用する場合は、`.env`に`ANTHROPIC_API_KEY`を設定し、`config/ai.php`の`default`オプションを`anthropic`に変更してください。

<a name="application-structure"></a>
### アプリケーション構成

Agent KitはLaravelの[ディレクトリ構成](/docs/{{version}}/structure)に沿っていますが、エージェント向けに簡素化し、いくつかの要素を追加しています:

<div class="content-list" markdown="1">

- `app/Ai/Agents`にはエージェントが格納されます。新しいアプリケーションは`Assistant`エージェントから始まります。
- `app/Ai/Tools`にはエージェントが呼び出せるツールが格納されます。Artisanは、`make:tool`を最初に実行したときにこのディレクトリを作成します。
- `routes/bot.php`には、エージェントをチャットプラットフォームに接続するボットが登録されます。
- `tests/Evals`にはeval（評価）が格納されます。evalは実際のプロンプトをエージェントに送信し、その回答を採点します。

</div>

<a name="building-your-first-agent"></a>
## 最初のエージェントの構築

各要素がどのように組み合わさるかを確認するため、Slackで質問に回答する天気エージェントを構築します。その指示を作成し、リアルタイムの天気データを検索するツールを与え、ターミナルでチャットし、eval（評価）で回答を検証し、Slackに接続します。

<a name="writing-the-instructions"></a>
### 指示の作成

新しいアプリケーションは`app/Ai/Agents/Assistant.php`の`Assistant`エージェントから始まります。このクラスでは、エージェントが従う指示と、呼び出せるツールが定義されています:

```php
<?php

namespace App\Ai\Agents;

use Laravel\Ai\Concerns\RemembersConversations;
use Laravel\Ai\Contracts\Agent;
use Laravel\Ai\Contracts\Conversational;
use Laravel\Ai\Contracts\HasTools;
use Laravel\Ai\Contracts\Tool;
use Laravel\Ai\Promptable;
use Laravel\Ai\Providers\Tools\ProviderTool;
use Stringable;

class Assistant implements Agent, Conversational, HasTools
{
    use Promptable, RemembersConversations;

    /**
     * Get the instructions that the agent should follow.
     */
    public function instructions(): Stringable|string
    {
        return <<<'MD'
        You are a helpful assistant.
        MD;
    }

    /**
     * Get the tools available to the agent.
     *
     * @return list<Agent|Tool|ProviderTool>
     */
    public function tools(): iterable
    {
        return [
            // ...Mcp::client('github')->tools(),
        ];
    }
}
```

[`RemembersConversations`](/docs/{{version}}/ai-sdk#remembering-conversations)トレイトは各会話をデータベースに保存するため、エージェントはSlackスレッドでの以前のメッセージを会話履歴として保持します。

エージェントの`instructions`メソッドは、プレーンな文字列または[Bladeビュー](/docs/{{version}}/blade)を返すことができます。ビューを返すことで、プロンプトにその日の日付などのリアルタイムのアプリケーションデータを直接含めることができます。新しいアプリケーションには`resources`ディレクトリが含まれていませんが、`resources/views/instructions/assistant.blade.php`を作成してください:

```blade
You are a weather assistant for a team spread across many cities.

Answer questions about the weather and nothing else. Keep replies to a
sentence or two. You are talking in a chat window, not writing a report.
Always name the city a reading is for.

Today is {{ now()->toFormattedDateString() }}.
```

次に、`instructions`メソッドがそのビューを返すように`app/Ai/Agents/Assistant.php`を更新してください:

```php
/**
 * Get the instructions that the agent should follow.
 */
public function instructions(): Stringable|string
{
    return view('instructions.assistant');
}
```

<a name="giving-the-agent-a-tool"></a>
### エージェントにツールを与える

ツールにより、エージェントはリアルタイムのデータを検索したり、アクションを実行したりできます。ツールがない場合、モデルはトレーニング中に学習したことしか参照できないため、今日の天気を確認する方法がありません。`make:tool` Artisanコマンドを使用して天気ツールを作成してください:

```shell
php artisan make:tool CurrentWeatherTool
```

すべてのツールは3つのメソッドを定義します。`description`はツールの機能を説明し、`schema`は受け入れる引数を宣言し、`handle`はモデルがツールを呼び出したときに実行されます。このツールは、無料でAPIキーを必要としない[Open-Meteo](https://open-meteo.com)からリアルタイムの天気データを取得します。`app/Ai/Tools/CurrentWeatherTool.php`の内容を次のコードで置き替えてください:

```php
<?php

namespace App\Ai\Tools;

use Illuminate\Contracts\JsonSchema\JsonSchema;
use Illuminate\Support\Facades\Http;
use Laravel\Ai\Contracts\Tool;
use Laravel\Ai\Tools\Request;
use Stringable;

class CurrentWeatherTool implements Tool
{
    /**
     * Get the description of the tool's purpose.
     */
    public function description(): Stringable|string
    {
        return 'Get the current weather in a city.';
    }

    /**
     * Execute the tool.
     */
    public function handle(Request $request): Stringable|string
    {
        $city = $request->string('city')->trim()->toString();

        $place = Http::get('https://geocoding-api.open-meteo.com/v1/search', [
            'name' => $city,
            'count' => 1,
        ])->json('results.0');

        if ($place === null) {
            return "No city named [{$city}] could be found. Ask the user to confirm the spelling.";
        }

        $current = Http::get('https://api.open-meteo.com/v1/forecast', [
            'latitude' => $place['latitude'],
            'longitude' => $place['longitude'],
            'current' => 'temperature_2m,wind_speed_10m',
        ])->json('current');

        return "{$place['name']}, {$place['country']}: {$current['temperature_2m']}°C, wind {$current['wind_speed_10m']} km/h.";
    }

    /**
     * Get the tool's schema definition.
     */
    public function schema(JsonSchema $schema): array
    {
        return [
            'city' => $schema->string()
                ->description('The city to look up, such as "Lisbon" or "Austin, Texas".')
                ->required(),
        ];
    }
}
```

最初のリクエストでは都市の座標を取得し、2番目のリクエストではその座標における現在の気温と風速を取得します。Open-Meteoで都市が見つからない場合、ツールはプレーンなメッセージを返すため、モデルはユーザーにスペルの確認を求められます。モデルは、ツールをいつ呼び出すか、どのような引数を渡すかを判断するために、`description`と`schema`の引数の説明を読み取ります。

次に、`tools`メソッドからツールを返すことで、`app/Ai/Agents/Assistant.php`にツールを登録してください:

```php
use App\Ai\Tools\CurrentWeatherTool;

/**
 * Get the tools available to the agent.
 *
 * @return list<Agent|Tool|ProviderTool>
 */
public function tools(): iterable
{
    return [
        new CurrentWeatherTool,
    ];
}
```

AI SDKは各ツールをクラス名でモデルに渡すため、プロンプト内で`CurrentWeatherTool`を名前で参照できます。すべての天気に関する質問でこのツールを使用するよう、`resources/views/instructions/assistant.blade.php`を更新してください:

```blade
You are a weather assistant for a team spread across many cities.

Use the `CurrentWeatherTool` tool before answering any question about the weather.
It is your only source, so never answer from memory.

Answer questions about the weather and nothing else. Keep replies to a
sentence or two. You are talking in a chat window, not writing a report.
Always name the city a reading is for.

Today is {{ now()->toFormattedDateString() }}.
```

<a name="registering-the-bot"></a>
### ボットの登録

[ボット](/docs/{{version}}/converse#defining-bots)は、エージェントを1つ以上のチャットプラットフォームに接続します。ボットは`routes/bot.php`に登録し、各ボットに名前、エージェントクラス、リスンする接続を指定します。新しいアプリケーションでは、`Assistant`がプラットフォーム接続なしで`assistant`として登録されています。ボットの名前を`weather`とし、`slack`接続を有効にするよう`routes/bot.php`を置き替えてください:

```php
<?php

use App\Ai\Agents\Assistant;
use Laravel\Converse\Facades\Converse;

Converse::agent('weather', Assistant::class)
    ->connection('slack');
```

ボットの名前はWebhookパスの一部になるため、このボットは`/converse/weather/slack`でSlackイベントを受信します。接続が完了すると、ボットはダイレクトメッセージやチャンネルのメンションに返信します。チャンネルスレッドで誰かがボットをメンションした後、Converseはボットをそのスレッドにサブスクライブするため、フォローアップの返信で再度メンションする必要はありません。

ボットの登録を確認するには、`converse:list` Artisanコマンドを実行してください:

```shell
php artisan converse:list
```

出力では、`weather`が`slack`と`terminal`をリスンする`agent`ボットとして表示されます。Converseはコマンドラインからチャットできるよう、`terminal`接続をすべてのボットに自動的に付加します:

```text
+---------+-------+-------------------------+-----------------+----------+-----------+
| Bot     | Kind  | Handlers                | Connections     | Debounce | Schedules |
+---------+-------+-------------------------+-----------------+----------+-----------+
| weather | agent | App\Ai\Agents\Assistant | slack, terminal | 0s       | -         |
+---------+-------+-------------------------+-----------------+----------+-----------+
```

<a name="chatting-with-the-agent"></a>
### エージェントとのチャット

エージェントをSlackに接続する前に、`converse:chat`を使用してターミナルでローカルに試してください。ターミナルチャットはシェル内で同期的に実行されるため、キュー・ワーカ、デプロイ、Slack Appは必要ありません:

```shell
php artisan converse:chat weather
```

天気について質問をしてください。エージェントが応答するにつれて、ターミナルには各ツール呼び出しとその出力に続いて、エージェントの返信、トークン数、経過時間が表示されます:

```text
 ┌ You ─────────────────────────────────────────────────────────┐
 │ Do I need a jacket in Lisbon?                                │
 └──────────────────────────────────────────────────────────────┘

  ⋮ is thinking...
  ⋮ Running CurrentWeatherTool...
  ⏺ CurrentWeatherTool(city: "Lisbon") 812ms
    ⎿ Lisbon, Portugal: 18.4°C, wind 12.6 km/h.

  weather ───────────────────────────────────────────────────────
  It is 18°C and breezy in Lisbon, so a light jacket is enough.

  498 tokens · 2.4s
```

チャットを終了するには`exit`と入力するか、Escapeキーを押してください。

<a name="evaluating-the-agent"></a>
### エージェントの評価

エージェントの表現は実行ごとに異なるため、正確な文字列アサーションは脆くなります。eval（評価）は実際のプロンプトをエージェントに送信し、各回答が指定した基準を満たしているかどうかをモデルに採点させます。Agent Kitには[Pest](https://pestphp.com)のevalプラグインが含まれており、`toSatisfy` expectationを提供します。`tests/Evals/AssistantTest.php`のサンプルのevalを天気エージェントのテストで置き替えてください:

```php
<?php

use App\Ai\Agents\Assistant;

it('reports the weather for a city', function () {
    expect(Assistant::class)
        ->prompt('Do I need a jacket in Lisbon?')
        ->toSatisfy('Gives the current temperature in Lisbon');
});
```

このevalはConverseスレッドを介さず`Assistant`へ直接プロンプトを送るため、エージェントはチャット中に受信する、Converseが追加する[組み込みツール](/docs/{{version}}/converse#agent-tools)（`ListMessages`など）を受け取りません。

Pestは通常のテスト実行時にはevalをスキップするため、ユニットテストを高速に保ち、コストもかかりません。`test` Composerスクリプトに`--evals`を渡してevalを実行してください:

```shell
composer test -- --evals
```

> [!WARNING]
> evalはAIプロバイダへのライブリクエストを送信し、デフォルトではOpenAIで各回答を採点するため、実行のたびにAPIコストが発生します。別のプロバイダで回答を採点するには、`.env`に`PEST_EVALS_LARAVEL_SCORING_PROVIDER`と`PEST_EVALS_LARAVEL_SCORING_MODEL`を設定してください。

<a name="deploying-the-agent"></a>
### エージェントのデプロイ

ボットをSlackに接続する前に、SlackがWebhookエンドポイントを検証し、イベントを配信できるよう、アプリケーションが公開HTTPS URLから到達可能である必要があります。エージェントをオンラインにする最速の方法は、[Laravel Cloud](https://cloud.laravel.com)へデプロイすることです。Laravel Cloudでは、各環境にHTTPS付きの無料の`laravel.cloud`ドメインが提供され、後からカスタムドメインを割り当てることもできます。

アプリケーションをGitHub、GitLab、BitbucketのいずれかのGitリポジトリへプッシュし、そのリポジトリからLaravel Cloudアプリケーションを作成してください。環境の設定で、データベースを割り当て、キュー・ワーカを有効にし、デプロイ前に`OPENAI_API_KEY`環境変数を追加してください。Converseは受信したすべてのSlackイベントをキューで処理するため、ボットが返信するにはキュー・ワーカが実行されている必要があります。

デプロイが完了すると、ボットのSlack Webhook URLは環境のドメインにボットのWebhookパスを続けたものになります:

```text
https://weather-agent.laravel.cloud/converse/weather/slack
```

> [!NOTE]
> デプロイ前にSlackでエージェントを試したい場合は、`composer run dev`を実行してローカル開発サーバとキュー・ワーカを同時に起動してください。[Expose](https://expose.dev)、[ngrok](https://ngrok.com)、[Cloudflare Tunnel](https://developers.cloudflare.com/tunnel/)などのトンネルを使用してそのサーバを公開し、`converse:setup`がアプリケーションのURLを尋ねたときにトンネルのHTTPS URLを入力してください。

<a name="connecting-the-agent-to-slack"></a>
### Slackへのエージェントの接続

Converseは`converse:setup` Artisanコマンドを介してボットをチャットプラットフォームに接続します。Converseは、ボットが登録されていない接続へのWebhookに対して`404`ステータスコードを返すため、ボットが`routes/bot.php`の`slack`接続にすでに登録されていることを確認してください。Slack用のセットアップコマンドを実行してください:

```shell
php artisan converse:setup slack
```

このコマンドでは、Slack Appの作成手順を案内し、その資格情報をローカルの`.env`ファイルに書き込み、Slack AppがボットのWebhook URLを指すように設定します。`converse:setup`が書き込んだ変数をLaravel Cloud環境の変数にコピーし、再デプロイしてください。次に、`php artisan converse:setup slack`を再度実行し、デプロイ済みのURLを入力してください。アプリケーションのURLが変わるたびに、このコマンドを再実行してください。

次に、チャンネルで`/invite @weather`を送信し、ボットが読み取るべき各チャンネルにボットを招待してください。ボットは招待なしでダイレクトメッセージを受信します。

次に、招待したチャンネルで`@weather`をメンションしてください。`CurrentWeatherTool`の実行中、Slackにはステータス"Running CurrentWeatherTool..."が表示され、その後ボットがスレッドで返信します。

ボットがスラッシュコマンドを使用する場合は、`converse:setup`が作成してくれないため、Slack Appの**Slash Commands**ページに追加してください。`converse:setup slack`を再度実行すると、既存のスラッシュコマンドが新しいURLを指すよう更新されます。

> [!NOTE]
> ボットがメンションに返信しない場合は、環境でキュー・ワーカが実行されていることと、`OPENAI_API_KEY`が設定されていることを確認してください。

<a name="next-steps"></a>
## 次のステップ

天気エージェントがSlackで質問に回答するようになったので、できることを拡張する準備が整いました。構造化出力を返すには[人によるツールの承認](/docs/{{version}}/ai-sdk#human-tool-approval)を要求し、プロバイダのフェイルオーバを設定し、テストでエージェントをフェイクするには、[AI SDKのドキュメント](/docs/{{version}}/ai-sdk)を参照してください。

インタラクティブカードの送信、スラッシュコマンドの処理、チャットでのメッセージへのリアクションについては、[Converseのドキュメント](/docs/{{version}}/converse)を参照してください。[AIエージェント](/docs/{{version}}/converse#ai-agents)セクションでは、[組み込みエージェントツール](/docs/{{version}}/converse#agent-tools)、[ツール承認](/docs/{{version}}/converse#tool-approvals)、[スケジュールされたターン](/docs/{{version}}/converse#scheduled-turns)について説明しています。

ボットを[Telegram](/docs/{{version}}/converse#telegram)、[GitHub](/docs/{{version}}/converse#github)、[Microsoft Teams](/docs/{{version}}/converse#microsoft-teams)に接続することもできます。接続は`routes/bot.php`に追加してください:

```php
use App\Ai\Agents\Assistant;
use Laravel\Converse\Facades\Converse;

Converse::agent('weather', Assistant::class)
    ->connection('slack', 'telegram', 'github', 'teams');
```

次に、新しい接続ごとに`converse:setup`を実行してください。例：`php artisan converse:setup telegram`。

Agent Kitには[Laravel MCP](/docs/{{version}}/mcp)も同梱されており、`config/mcp.php`にはすでにGitHub、Linear、Playwright用のクライアントが定義されています。エージェントに[MCPサーバのツール](/docs/{{version}}/ai-sdk#mcp-tools)を使わせるには、`app/Ai/Agents/Assistant.php`の`tools`メソッドからそれらを返してください:

```php
use App\Ai\Tools\CurrentWeatherTool;
use Laravel\Mcp\Facades\Mcp;

/**
 * Get the tools available to the agent.
 *
 * @return list<Agent|Tool|ProviderTool>
 */
public function tools(): iterable
{
    return [
        new CurrentWeatherTool,
        ...Mcp::client('github')->tools(),
    ];
}
```

`github`クライアントはGitHub personal access tokenで認証するため、ツールを返す前に`.env`に`MCP_GITHUB_TOKEN`を設定してください。
