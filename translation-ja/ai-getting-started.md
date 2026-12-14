# AI: はじめに

- [イントロダクション](#ai-introduction)
- [既存のアプリケーションへのAIの追加](#adding-ai-to-an-existing-application)
- [新しいエージェントの構築](#building-a-new-agent)

<a name="ai-introduction"></a>
## イントロダクション

Laravelは、既存のアプリケーションに単一のAI機能を追加する場合でも、ゼロからスタンドアロンのエージェントを構築する場合でも、アプリケーションにAIを組み込むためのファーストパーティパッケージを提供しています。各パッケージは作業の一部を担い、単独で使用することも、組み合わせて使用することもできます:

<div class="content-list" markdown="1">

- [Laravel AI SDK](/docs/{{version}}/ai-sdk)は、OpenAI、Anthropic、GeminiなどのAIプロバイダ向けの統一APIを提供します。これを使用して、エージェントとそのツールを構築したり、画像を生成したり、音声を文字起こししたり、埋め込みを作成したりできます。
- [Laravel Converse](/docs/{{version}}/converse)は、エージェントをSlack、Telegram、GitHub、Microsoft Teams、およびアプリケーション自体のページ上のWebチャットに接続します。
- [Laravel MCP](/docs/{{version}}/mcp)は、ChatGPTやClaudeなどのAIクライアントがアプリケーションと対話できるようにし、エージェントが外部のMCPサーバ上のツールを呼び出せるようにします。
- [Laravel Boost](/docs/{{version}}/boost)は、Claude CodeやCursorなどのコーディングエージェントにLaravelのガイドライン、ドキュメント、ツールを提供し、正確なLaravelコードを記述できるようにします。

</div>

どこから始めるかは、既存のアプリケーションにAIを追加するのか、新しいエージェントを構築するのかによって異なります。

<a name="adding-ai-to-an-existing-application"></a>
## 既存のアプリケーションへのAIの追加

既存のLaravelアプリケーションにAIを追加したい場合は、[AI SDK](/docs/{{version}}/ai-sdk)から始めてください。ドキュメントの要約、サポートチケットの分類、自社データに基づく質問への回答など、PHPコードからモデルを呼び出すために必要なすべてが提供されます。

Slack、Telegram、GitHub、Microsoft Teams、または自社のページ上のチャットウィジェットでユーザーにエージェントとチャットしてもらいたい場合は、[Laravel Converse](/docs/{{version}}/converse)を追加してください。Converseはオプションであるため、チャット統合が必要なときにいつでもインストールできます。

ChatGPTやClaudeなどのAIクライアントにアプリケーションのデータを読み取らせたり、ユーザー向けにアクションを実行させたりするには、[Laravel MCP](/docs/{{version}}/mcp)を追加してください。これにより、アプリケーションの一部をMCPクライアントが呼び出せるツール、リソース、プロンプトとして公開できます。逆方向にも機能します。エージェントはGitHubやLinearなどの[外部MCPサーバに接続](/docs/{{version}}/mcp#client)し、それらのサーバが提供するツールを使用できます。

<a name="building-a-new-agent"></a>
## 新しいエージェントの構築

新しいエージェントを構築する場合は、[Agent Kit](/docs/{{version}}/agent-kit)から始めてください。Agent Kitは、AI SDK、Converse、Laravel MCP、Laravel Boostがインストールされ、連携するよう設定された状態で提供されるLaravelスターターキットです。会話メモリ、Webhookルーティング、キュー処理がすでに設定されているため、1つのコマンドでアプリケーションを作成し、すぐにエージェントの記述を始められます。

Agent KitにはWebフロントエンドやユーザー認証は含まれていません。アプリケーション自体のページ上でユーザーにエージェントとチャットしてもらいたい場合は、Laravelのフルスタック[スターターキット](/docs/{{version}}/starter-kits)のいずれかから始めて、代わりにAI SDKとConverseを追加してください。
