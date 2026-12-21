# Laravel Scout

- [イントロダクション](#introduction)
- [インストール](#installation)
    - [キュー投入](#queueing)
- [ドライバ動作要件](#driver-prerequisites)
    - [Algolia](#algolia)
    - [Meilisearch](#meilisearch)
    - [Typesense](#typesense)
    - [Turbopuffer](#turbopuffer)
- [設定](#configuration)
    - [検索可能データの設定](#configuring-searchable-data)
- [データベース／コレクションエンジン](#database-and-collection-engines)
    - [データベースエンジン](#database-engine)
    - [コレクションエンジン](#collection-engine)
- [サードパーティエンジン設定](#third-party-engine-configuration)
    - [モデルインデックスの設定](#configuring-model-indexes)
    - [Algolia](#algolia-configuration)
    - [Meilisearch](#meilisearch-configuration)
    - [Typesense](#typesense-configuration)
    - [Turbopuffer](#turbopuffer-configuration)
- [サードパーティエンジンインデックス](#indexing)
    - [バッチ取り込み](#batch-import)
    - [レコード追加](#adding-records)
    - [レコード更新](#updating-records)
    - [レコード削除](#removing-records)
    - [インデックスの一時停止](#pausing-indexing)
    - [条件付き検索可能モデルインスタンス](#conditionally-searchable-model-instances)
- [検索](#searching)
    - [Where節](#where-clauses)
    - [Semantic Search](#semantic-search)
    - [ペジネーション](#pagination)
    - [ソフトデリート](#soft-deleting)
    - [エンジンの検索のカスタマイズ](#customizing-engine-searches)
- [カスタムエンジン](#custom-engines)

<a name="introduction"></a>
## イントロダクション

[Laravel Scout](https://github.com/laravel/scout)（Scout、斥候）は、[Eloquentモデル](/docs/{{version}}/eloquent)へ、シンプルなドライバベースのフルテキストサーチを提供します。モデルオブサーバを使い、Scoutは検索インデックスを自動的にEloquentレコードと同期します。

coutは組み込みの`database`エンジンを搭載しており、MySQL／PostgreSQLのフルテキストインデックスと`LIKE`句を使用して既存のデータベースを検索するため、外部サービスは必要ありません。ほとんどのアプリケーションでは、これで十分です。Laravelで使用できるすべての検索オプションの概要は、[検索ドキュメント](/docs/{{version}}/search)を参照してください。

Scoutには、タイポトレランス（打ち間違い許容）、ファセットフィルタリング、大規模なジオサーチなどの機能が必要な場合のために、[Algolia](https://www.algolia.com/)、[Meilisearch](https://www.meilisearch.com)、[Typesense](https://typesense.org)、[Turbopuffer](https://turbopuffer.com)のドライバも用意しています。ローカル開発用の"collection"ドライバも利用でき、[カスタムエンジン](#custom-engines)を自由に作成することさえも可能です。

<a name="installation"></a>
## インストール

最初に、Composerパッケージマネージャを使い、Scoutをインストールします。

```shell
composer require laravel/scout
```

Scoutをインストールした後、`vendor:publish` Artisanコマンドを実行してScout設定ファイルをリソース公開する必要があります。このコマンドは、`scout.php`設定ファイルをアプリケーションの`config`ディレクトリへリソース公開します。

```shell
php artisan vendor:publish --provider="Laravel\Scout\ScoutServiceProvider"
```

最後に、検索可能にしたいモデルに`Laravel\Scout\Searchable`トレイトを追加します。このトレイトは、モデルを検索ドライバと自動的に同期させるモデルオブザーバを登録します。

```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Laravel\Scout\Searchable;

class Post extends Model
{
    use Searchable;
}
```

<a name="queueing"></a>
### キュー投入

`database`または`collection`以外のエンジンを使用する場合、ライブラリを使用する前に[キュードライバ](/docs/{{version}}/queues)の設定を考慮すべきです。キューワーカを実行することで、Scoutはモデル情報を検索インデックスに同期する全ての操作をキューに投入し、アプリケーションのWebインターフェイスのレスポンス時間を大幅に改善できます。

キュードライバを設定したら、`config/scout.php`設定ファイルの`queue`オプションの値を`true`へ設定してください。

```php
'queue' => true,
```

`queue`オプションを`false`に設定している場合でも、AlgoliaやMeilisearchなどの一部のScoutドライバは、常に非同期でレコードをインデックスすることを忘れないでください。言い換えると、Laravelアプリケーション内でインデックス操作が完了しても、検索エンジン自体には、新しいレコードや更新したレコードがすぐに反映されない場合があります。

Scoutジョブで使用する接続とキューを指定するには、`queue`設定オプションを配列で定義してください。

```php
'queue' => [
    'connection' => 'redis',
    'queue' => 'scout'
],
```

もちろん、Scoutジョブが利用するコネクションやキューをカスタマイズする場合は、そのコネクションやキューでジョブを処理するキューワーカを実行する必要があります。

```shell
php artisan queue:work redis --queue=scout
```

<a name="unique-jobs"></a>
#### ユニークジョブ

アプリケーションで頻繁に書き込みが行われ場合は、Scoutが同じモデルレコードに対して重複したジョブをキューに投入するのを防ぎたい場合があるでしょう。通常はサービスプロバイダの`boot`メソッド内で、`MakeSearchableUniquely`と`RemoveFromSearchUniquely`ジョブクラスを登録することで、ユニークなインデックス作成ジョブを選択できます。

```php
use Laravel\Scout\Jobs\MakeSearchableUniquely;
use Laravel\Scout\Jobs\RemoveFromSearchUniquely;
use Laravel\Scout\Scout;

Scout::makeSearchableUsing(MakeSearchableUniquely::class);
Scout::removeFromSearchUsing(RemoveFromSearchUniquely::class);
```

これらのジョブは、Laravel [ユニークジョブクラス](/docs/{{version}}/queues#unique-jobs を使用して、一致するジョブがすでにキューに存在している間、同じ検索可能モデルレコードに対して重複したインデックス作成操作をキューへディスパッチするのを回避します。

<a name="job-attempts-and-backoff"></a>
#### ジョブの試行回数とバックオフ

検索エンジンが一時的に利用できなくなったり応答が遅くなったりすると、Scoutのインデックス作成ジョブが失敗することがあります。検索エンジンが回復する時間を確保するため、`config/scout.php`設定ファイルに`jobs`オプションを追加して、`MakeSearchable`および`RemoveFromSearch`ジョブの[最大試行回数](/docs/{{version}}/queues#max-attempts)、[バックオフ](/docs/{{version}}/queues#dealing-with-failed-jobs)、[最大例外数](/docs/{{version}}/queues#max-exceptions)を設定できます:

```php
'jobs' => [
    'tries' => 3,
    'backoff' => [1, 5, 10],
    'max_exceptions' => 2,
],
```

`Scout::makeSearchableUsing`または`Scout::removeFromSearchUsing`メソッドを使用してカスタムジョブクラスを登録している場合、それらのクラスで定義された`tries`、`backoff`、`maxExceptions`の値がこれらのオプションより優先されます。

<a name="driver-prerequisites"></a>
## ドライバ動作要件

<a name="algolia"></a>
### Algolia

Algoliaドライバを使用する場合、Algolia `id`と`secret`接続情報を`config/scout.php`設定ファイルで設定する必要があります。接続情報を設定し終えたら、Algolia PHP SDKをComposerパッケージマネージャで、インストールする必要があります。

```shell
composer require algolia/algoliasearch-client-php
```

<a name="meilisearch"></a>
### Meilisearch

[Meilisearch](https://www.meilisearch.com)は、全文検索、セマンティック検索、ハイブリッド検索に対応した高速なオープンソースの検索エンジンです。ローカルマシンへのMeilisearchのインストール方法がわからない場合は、Laravelの公式Docker開発環境である、[Laravel Sail](/docs/{{version}}/sail#meilisearch)を利用できます。本番環境では、Meilisearchを[セルフホスト](https://www.meilisearch.com/docs/learn/self_hosted/getting_started_with_self_hosted_meilisearch)するか、[Meilisearch Cloud](https://www.meilisearch.com/cloud)を利用できます。

Meilisearchドライバを使用する場合は、Composerパッケージマネージャを使用して、Meilisearch PHP SDKをインストールする必要があります。

```shell
composer require meilisearch/meilisearch-php http-interop/http-factory-guzzle
```

次に、アプリケーションの`.env`ファイル内の`SCOUT_DRIVER`環境変数とMeilisearch `host`と`key`認証情報を設定します。

```ini
SCOUT_DRIVER=meilisearch
MEILISEARCH_HOST=http://127.0.0.1:7700
MEILISEARCH_KEY=masterKey
```

Meilisearch の詳細は、[Meilisearchドキュメント](https://www.meilisearch.com/docs/getting_started/overview)を参照してください。

<a name="typesense"></a>
### Typesense

[Typesense](https://typesense.org)は、光のように早いオープンソース検索エンジンで、キーワード検索、セマンティック検索、ジオ検索、ベクトル検索をサポートしています。

Typesenseを[セルフホスト](https://typesense.org/docs/guide/install-typesense.html#option-2-local-machine-self-hosting)することも、[Typesense Cloud](https://cloud.typesense.org)を利用することもできます。

ScoutでTypesenseを使用開始するには、Composerパッケージマネージャにより、Typesense PHP SDKをインストールします。

```shell
composer require typesense/typesense-php
```

次に、アプリケーションの.envファイルで、`SCOUT_DRIVER`環境変数と、TypesenseホストとAPIキーの認証情報を設定します。

```ini
SCOUT_DRIVER=typesense
TYPESENSE_API_KEY=masterKey
TYPESENSE_HOST=localhost
```

[Laravel Sail](/docs/{{version}}/sail)を使用している場合は、Dockerコンテナ名に合わせて`TYPESENSE_HOST`環境変数を調整する必要があるかもしれません。また、オプションでインストールのポート、パス、プロトコルを指定することもできます。

```ini
TYPESENSE_PORT=8108
TYPESENSE_PATH=
TYPESENSE_PROTOCOL=http
```

Typesenseコレクションの追加設定とスキーマ定義は、アプリケーションの`config/scout.php`設定ファイルにあります。Typesenseに関するより詳しい情報は、[Typesenseドキュメント](https://typesense.org/docs/guide/#quick-start)を参照してください。

<a name="turbopuffer"></a>
### Turbopuffer

[Turbopuffer](https://turbopuffer.com)は、フルテキスト検索、セマンティック検索、ハイブリッド検索をサポートする検索エンジンです。Turbopufferドライバを使用するには、`SCOUT_DRIVER`環境変数を設定し、Turbopuffer APIキーを指定します。

```ini
SCOUT_DRIVER=turbopuffer
TURBOPUFFER_API_KEY=tpuf_...
TURBOPUFFER_REGION=gcp-us-central1
```

`TURBOPUFFER_REGION`環境変数はオプションで、デフォルトは`gcp-us-central1`です。

<a name="configuration"></a>
## 設定

<a name="configuring-searchable-data"></a>
### Searchableデータの設定

特定のモデルの`toArray`形式のすべてをその検索インデックスへデフォルトで保存します。検索インデックスに同期するデータをカスタマイズしたい場合は、モデルの`toSearchableArray`メソッドをオーバーライドしてください。

```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Laravel\Scout\Searchable;

class Post extends Model
{
    use Searchable;

    /**
     * モデルのindexableなデータ配列を取得
     *
     * @return array<string, mixed>
     */
    public function toSearchableArray(): array
    {
        $array = $this->toArray();

        // データ配列のカスタマイズ…

        return $array;
    }
}
```

あるいは、`SearchUsing`属性を使用してモデルの検索可能フィールドを列挙することもできます。Scoutはこれらのフィールドからモデルの検索可能配列を構築するため、`toSearchableArray`メソッドを定義する必要はありません。関連モデルの属性はドット記法で、JSONカラム内の値は`->`オペレータで含めることができます:

```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Laravel\Scout\Attributes\SearchUsing;
use Laravel\Scout\Searchable;

#[SearchUsing(['title', 'body', 'meta->subtitle', 'author.name', 'tags.name'])]
class Post extends Model
{
    use Searchable;
}
```

このモデルの検索可能配列には、投稿の`title`と`body`、`meta`JSONカラム内の`subtitle`、投稿者の名前、タグ名のリストが含まれます。Scoutはモデルがインデックス化される前に`author`と`tags`リレーションをイーガーロードします。[データベースエンジン](#database-engine)を使用する場合、関連フィールドは関連モデルのテーブルに対する"where exists"クエリを使用して検索されます。

`SearchUsing`属性は継承されるため、`Post`を継承するモデルも同じフィールドを使用して検索されます。

関連フィールドとJSONフィールドはネストされたオブジェクトとしてインデックス化されるため、上記の検索可能配列には`name`キーを持つ`author`オブジェクトが含まれます。代わりにフィールドをネストしない名前でインデックス化したい場合は、文字列キーを使用してエイリアスを付与します:

```php
#[SearchUsing(['title', 'body', 'subtitle' => 'meta->subtitle', 'author' => 'author.name', 'tags' => 'tags.name'])]
class Post extends Model
{
    use Searchable;
}
```

エイリアスが付与されたフィールドはそのエイリアス名でインデックス化されるため、このモデルの検索可能配列には`subtitle`、`author`、`tags`キーが含まれます。エイリアスはすべてのエンジンで[where句](#where-clauses)に使用でき、`SearchUsingPrefix`属性など、フィールドのパスを指定できる箇所でも使用できます。データベースエンジンまたはコレクションエンジンを使用する場合、Scoutはエイリアスに対するwhere句を、関連モデルまたはJSONカラムに対するクエリに変換します:

```php
$posts = Post::search('Laravel')->where('author', 'Taylor Otwell')->get();
```

> [!NOTE]
> サードパーティエンジンはモデルの検索可能配列内のフィールドでのみフィルタできるため、フィルタに使用するフィールドはすべて`SearchUsing`属性に列挙する必要があります。

<a name="configuring-search-engines-per-model"></a>
#### モデルエンジンの設定

検索時、Scoutは通常、アプリケーションの`scout`設定ファイルで指定したデフォルトの検索エンジンを使用します。ただし、モデルの`searchableUsing`メソッドをオーバーライドすれば、指定のモデル検索エンジンへ変更できます。

```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Laravel\Scout\Engines\Engine;
use Laravel\Scout\Scout;
use Laravel\Scout\Searchable;

class User extends Model
{
    use Searchable;

    /**
     * モデルのインデックスに使用するエンジンの取得
     */
    public function searchableUsing(): Engine
    {
        return Scout::engine('meilisearch');
    }
}
```

<a name="database-and-collection-engines"></a>
## データベース／コレクションエンジン

<a name="database-engine"></a>
### データベースエンジン

> [!WARNING]
> データベースエンジンは現在、MySQLとPostgreSQLをサポートしており、両方とも高速なフルテキストカラムインデックスをサポートしています。

`database`エンジンは、MySQL／PostgreSQLのフルテキストインデックスと`LIKE`句を使用して、既存のデータベースを直接検索します。多くのアプリケーションにとって、これは検索を追加する最もシンプルで実用的な方法であり、外部サービスや追加のインフラストラクチャは必要ありません。

データベースエンジンを使用するには、環境変数`SCOUT_DRIVER`を`database`に設定してください。

```ini
SCOUT_DRIVER=database
```

設定を完了したら、[Searchableなデータを定義](#configuring-searchable-data)し、モデルに対して[検索クエリの実行](#searching)を使用開始できます。サードパーティのエンジンとは異なり、データベースエンジンは個別のインデックス作成ステップを必要とせず、データベーステーブルを直接検索します。

<a name="database-semantic-and-hybrid-search"></a>
#### セマンティックとハイブリッド検索

`pgvector`拡張機能を備えたPostgreSQLを使用する場合、データベースエンジンはセマンティック検索とハイブリッド検索をサポートします。使い始めるには、モデルのテーブルにNULLを許容するベクトルカラムとフルテキストインデックスを追加します。Scoutはモデルを永続化した後に埋め込みを保存するため、ベクトルカラムはNULL許容でなければなりません。

```php
Schema::ensureVectorExtensionExists();

Schema::table('articles', function (Blueprint $table) {
    // ...

    $table->vector('embedding', dimensions: 1536)->nullable();
    $table->vectorIndex('embedding');
    $table->fullText(['title', 'body']);
});
```

次に、モデルに`toSearchableEmbedding`メソッドを定義します。このメソッドは、Scoutが埋め込む必要のあるソーステキスト、または事前に計算済みの埋め込み配列を返します。Scoutはデフォルトで埋め込みを`embedding`カラムに保存します。別のカラムを使用するには、モデルで`searchableEmbeddingColumn`メソッドを定義します。

#### データベース検索戦略のカスタマイズ

デフォルトでは、データベースエンジンは[Searchableとして設定](#configuring-searchable-data)したすべてのモデル属性に対して`LIKE`クエリを実行します。しかし、特定のカラムに対し、より効率的な検索戦略を割り当てることもできます。 `SearchUsingFullText`属性はそのカラムにデータベースのフルテキストインデックスを使用し、`SearchUsingPrefix`は文字列全体の中を検索（`%example%`）する代わりに、文字列の先頭（`example%`）のみを一致させます。

この動作を定義するには、モデルの`toSearchableArray`メソッドへPHP属性を割り当てます。属性のないカラムは、引き続きデフォルトの`LIKE`戦略を使用します。

```php
use Laravel\Scout\Attributes\SearchUsingFullText;
use Laravel\Scout\Attributes\SearchUsingPrefix;

/**
 * モデルのインデックス可能なデータ配列の取得
 *
 * @return array<string, mixed>
 */
#[SearchUsingPrefix(['id', 'email'])]
#[SearchUsingFullText(['bio'])]
public function toSearchableArray(): array
{
    return [
        'id' => $this->id,
        'name' => $this->name,
        'email' => $this->email,
        'bio' => $this->bio,
    ];
}
```

これらの属性は、[SearchUsing](#configuring-searchable-data)属性と同様にモデルクラスにも割り当てることができます。`toSearchableArray`メソッドに同じ属性が割り当てられている場合、メソッドの属性が優先されます:

```php
use Laravel\Scout\Attributes\SearchUsing;
use Laravel\Scout\Attributes\SearchUsingFullText;
use Laravel\Scout\Attributes\SearchUsingPrefix;

#[SearchUsing(['id', 'name', 'email', 'bio', 'company.name'])]
#[SearchUsingPrefix(['id', 'email', 'company.name'])]
#[SearchUsingFullText(['bio'])]
class User extends Model
{
    use Searchable;
}
```

`company.name`のような関連フィールドを検索する場合、Scoutは関連モデルの検索戦略を使用します。たとえば、`Company`モデルが`name`カラムに`SearchUsingFullText`属性を割り当てている場合、`company.name`フィールドはフルテキストインデックスを使用して検索されます。関連フィールドに`SearchUsingPrefix`属性を直接割り当てることもできます。

> [!WARNING]
> カラムがフルテキストクエリ制約を使用するように指定する前に、そのカラムに[フルテキストインデックス](/docs/{{version}}/migrations#available-index-types)を確実に割り当ててください。

<a name="postgresql-full-text-search"></a>
#### PostgreSQLの全文検索

PostgreSQLを使用する場合、Scoutは保存済みの`tsvector`カラムを検索し、インデックスと重み付けを利用した全文検索を実行できます。まず、マイグレーションで`searchable`メソッドを使用し、生成カラム`search_vector`とそのGINインデックスを追加します。

```php
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

Schema::table('posts', function (Blueprint $table) {
    $table->searchable(['title' => 'A', 'body' => 'D']);
});
```

カラムの重みは、最も高い`A`から最も低い`D`まで指定できます。重みを指定せずに`['title', 'body']`のようにカラム名の配列を渡すこともできます。この場合、各カラムにデフォルトの重み`D`を割り当てます。PostgreSQLは、元のカラムが変更されると、生成カラムを自動的に更新します。

次に、モデルの`toSearchableArray`メソッドに`SearchUsingFullText`属性を適用し、`vector`オプションを`true`に設定します。

```php
use Laravel\Scout\Attributes\SearchUsingFullText;

/**
 * モデルのインデックス可能なデータ配列の取得
 *
 * @return array<string, mixed>
 */
#[SearchUsingFullText(['search_vector'], ['vector' => true])]
public function toSearchableArray(): array
{
    return ['search_vector' => null];
}
```

カラム名だけを指定すれば十分です。Scoutは保存済みの値を直接検索します。ほかの属性に対する`LIKE`句が追加されると、PostgreSQLがGINインデックスを使用できなくなる可能性があるため、ベクトルカラムだけを返してください。

`searchable`メソッドでは、テキスト検索設定、トライグラムインデックスを作成するカラム、カスタムのベクトルカラム名も指定できます。

```php
$table->searchable(
    columns: ['title' => 'A', 'body' => 'D'],
    language: 'english',
    trigram: ['title'],
    tsvector: 'search_vector',
);
```

マイグレーションをロールバックする際に、生成カラムとそのインデックスを削除するには、同じトライグラムカラムとベクトルカラム名を指定して、`dropSearchable`メソッドを使用します。

```php
Schema::table('posts', function (Blueprint $table) {
    $table->dropSearchable(trigram: ['title'], tsvector: 'search_vector');
});
```

#### PostgreSQLの検索オプション

`SearchUsingFullText` 属性の第２引数を使用すると、PostgreSQLの全文検索をカスタマイズできます。

| オプション | 説明 | デフォルト |
| --- | --- | --- |
| `vector` | 全文検索対象のカラムが、保存済みの `tsvector` カラムかどうかを指定します。 | `false` |
| `language` | `english` や `public.english_unaccent` などのテキスト検索設定を指定します。 | `english` |
| `mode` | クエリの構文を指定します。`plain`、`phrase`、`websearch`、`raw` を指定できます。 | `plain` |
| `rank` | ランキング関数を指定します。`ts_rank` または `ts_rank_cd` を指定できます。 | `ts_rank` |
| `trigram` | タイプミスを許容した検索に使用するカラム名、またはカラム名の配列を指定します。 | なし |
| `trigram_mode` | トライグラム検索を `fallback` として使用するか、`blend` によって全文検索の結果と組み合わせるかを指定します。 | `fallback` |

`plain`モードはすべての検索語を含む結果を検索し、`phrase`モードは検索語が指定した順序で並ぶ結果を検索します。`websearch`モードは、引用符で囲んだフレーズや除外する語句など、Web検索形式の構文をサポートします。`raw`モードでは、PostgreSQLの`tsquery`構文を使用できます。保存済みのベクトルカラムを検索する場合、`language`には、そのカラムの生成時に使用したテキスト検索設定と同じものを指定する必要があります。

タイプミスを許容した検索を有効にするには、マイグレーションと属性の両方でトライグラムカラムを指定します。

```php
#[SearchUsingFullText(['search_vector'], ['vector' => true, 'trigram' => ['title']])]
public function toSearchableArray(): array
{
    return ['search_vector' => null];
}
```

デフォルトでは、最初の検索で結果が見つからなかった場合に限り、Scoutはトライグラム検索を使って再検索します。`trigram_mode`を`blend`に設定すると、全文検索の結果にトライグラム検索の結果も加え、関連性のランキングにトライグラムの類似度を反映できます。

> [!WARNING]
> トライグラム検索を使用するには、接続先の検索パスで`pg_trgm`拡張機能を利用できる必要があります。トライグラムカラムを指定すると、`searchable`マイグレーションメソッドがこの拡張機能を作成します。そのため、マイグレーションを実行するデータベースユーザーには、拡張機能を作成する権限が必要です。

個々の検索で`options`メソッドを使用すると、`mode`、`language`、`rank`、`trigram`、`trigram_mode`の各オプションを上書きできます。

```php
$posts = Post::search('"laravel scout"')->options(['mode' => 'websearch'])->get();
```

<a name="collection-engine"></a>
### コレクションエンジン

「コレクション」エンジンは、迅速なプロトタイプ、非常に小さなデータセット（数百レコード程度）、またはテストの実行を目的としています。データベースから可能なすべてのレコードを取得し、PHPでLaravelの`Str::is`ヘルパを使用してそれらをフィルタリングするため、インデックス作成やデータベース固有の機能は必要ありません。最小のユースケースを超えるものは、代わりに[データベースエンジン](#database-engine)を使用する必要があります。

コレクションエンジンを使用するには、`SCOUT_DRIVER`環境変数の値を`collection`に設定するか、アプリケーションの`scout`設定ファイルで`collection`ドライバを直接指定してください。

```ini
SCOUT_DRIVER=collection
```

使用するドライバとしてコレクションドライバを指定したら、モデルに対して[検索クエリの実行](#searching)を開始できます。Algolia、Meilisearch、Typesenseのインデックスにシードするために必要なインデックス作成などの検索エンジンインデックス作成は、コレクションエンジンを使用する場合には不要です。

#### データベースエンジンとの違い

データベースエンジンは、一致するレコードを効率的に見つけるために全文検索インデックスや`LIKE`句を使用しますが、コレクションエンジンはすべてのレコードを取得し、PHP内でそれらをフィルタリングします。コレクションエンジンは、Laravelがサポートするすべてのリレーショナルデータベース（SQLiteやSQL Serverを含む）で動作するため、最もポータブルな選択肢です。しかし、データベースエンジンよりも大幅に効率が劣るため、大規模なデータセットには使用しないでください。

<a name="third-party-engine-configuration"></a>
## サードパーティエンジン設定

以下の設定オプションは、Algolia、Meilisearch、Typesenseなどのサードパーティ検索エンジンを使用する場合にのみ関連します。もし[データベースエンジン](#database-engine)を使用している場合は、このセクションをスキップしてください。

<a name="configuring-model-indexes"></a>
### モデルインデックスの設定

サードパーティエンジンを使用する場合、各Eloquentモデルは、そのモデルのすべてのSearchableレコードを含む指定検索「インデックス」と同期させます。デフォルトでは、各モデルはモデルの典型的な「テーブル」名と一致するインデックスに保存されます。通常、これはモデル名の複数形ですが、モデルの`searchableAs`メソッドをオーバーライドすれば、モデルのインデックスを自由にカスタマイズできます。

```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Laravel\Scout\Searchable;

class Post extends Model
{
    use Searchable;

    /**
     * モデルに関連付けているインデックスの名前を取得
     */
    public function searchableAs(): string
    {
        return 'posts_index';
    }
}
```

あるいは、`SearchableAs`属性を使用してモデルのインデックスを指定できます。この属性を使用する場合でも、アプリケーションの`scout`設定ファイルで定義した`prefix`は、インデックス名の先頭へ引き続き付加します。

```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Laravel\Scout\Attributes\SearchableAs;
use Laravel\Scout\Searchable;

#[SearchableAs('posts_index')]
class Post extends Model
{
    use Searchable;
}
```

> [!NOTE]
> `searchableAs`と`SearchableAs`メソッドは、常にモデルのデータベーステーブルを直接検索するデータベースエンジンを使用する場合には効果がありません。

<a name="configuring-the-model-id"></a>
#### モデルIDの設定

Scoutはデフォルトで、モデルの主キーを一意のID／キーとして使用し、検索インデックスに保存します。サードパーティ製のエンジンを使用する際に、この動作をカスタマイズする必要がある場合は、モデルの`getScoutKey`、`getScoutKeyName`、`getScoutKeyType`メソッドをオーバーライドできます。`getScoutKeyType`メソッドは、検索結果に一致するモデルをScoutがどのようにクエリするかを指定します。そのため、カスタムキーが整数型でない場合は、`string`を返す必要があります。

```php
<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Laravel\Scout\Searchable;

class User extends Model
{
    use Searchable;

    /**
     * モデルをインデックスするために使用する値を取得
     */
    public function getScoutKey(): mixed
    {
        return $this->email;
    }

    /**
     * モデルをインデックスするために使用するキー名を取得
     */
    public function getScoutKeyName(): mixed
    {
        return 'email';
    }

    /**
     * モデルのクエリに使用するキーの型を取得
     */
    public function getScoutKeyType(): string
    {
        return 'string';
    }
}
```

<a name="algolia-configuration"></a>
### Algolia

<a name="algolia-index-settings"></a>
#### インデックス設定

Algoliaのインデックスへ設定を追加したい場合もあるでしょう。これらの設定はAlgoliaのUIから管理できますが、アプリケーションの`config/scout.php`設定ファイルで直接インデックス設定の望ましい状態を管理する方が効率的な場合もあります。

このアプローチにより、アプリケーションの自動デプロイパイプラインを通じて、これらの設定をデプロイできるようになります。手作業による設定を回避し、複数の環境間での一貫性を確保できます。フィルタリング可能な属性、ランキング、ファセット、もしくは[サポート済みのその他の設定](https://www.algolia.com/doc/rest-api/search/#tag/Indices/operation/setSettings)を設定可能です。

これを始めるには、アプリケーションの`config/scout.php`設定ファイルへ各インデックスの設定を追加します。

```php
use App\Models\User;
use App\Models\Flight;

'algolia' => [
    'id' => env('ALGOLIA_APP_ID', ''),
    'secret' => env('ALGOLIA_SECRET', ''),
    'index-settings' => [
        User::class => [
            'searchableAttributes' => ['id', 'name', 'email'],
            'attributesForFaceting'=> ['filterOnly(email)'],
            // その他の設定項目…
        ],
        Flight::class => [
            'searchableAttributes'=> ['id', 'destination'],
        ],
    ],
],
```

指定するインデックスの元となるモデルが、ソフトデリート可能で、`index-settings`配列に含まれている場合、Scoutはそのインデックスのソフトデリート済みモデルに対するファセットを自動的にサポートします。ソフトデリート可能なモデルインデックスに対し定義するファセット属性が他にない場合は、そのモデルに対して`index-settings`配列に空のエントリを追加するだけです。

```php
'index-settings' => [
    Flight::class => []
],
```

アプリケーションのインデックス設定を行った後は、`scout:sync-index-settings` Artisanコマンドを起動する必要があります。このコマンドは現在設定しているインデックス設定をAlgoliaへ通知します。このコマンドをデプロイプロセスの一部とすると便利でしょう。

```shell
php artisan scout:sync-index-settings
```

<a name="algolia-identifying-users"></a>
#### ユーザーの識別

Scoutは、Algoliaを使用している場合、ユーザーを自動識別できます。認証済みユーザーを検索操作に関連付けることは、Algoliaのダッシュボード内で検索分析を表示する際に役立ちます。アプリケーションの`.env`ファイルで、`SCOUT_IDENTIFY`環境変数を`true`として定義することで、ユーザー識別を有効にできます。

```ini
SCOUT_IDENTIFY=true
```

この機能を有効にすると、リクエストのIPアドレスと認証済みユーザーの主要な識別子もAlgoliaに渡されるため、このデータはユーザーが行うすべての検索リクエストに関連付けられます。

<a name="meilisearch-configuration"></a>
### Meilisearch

<a name="meilisearch-index-settings"></a>
#### インデックス設定

Meilisearchでは、フィルタリング可能な属性、ソート可能な属性、および[その他のサポートされている設定フィールド](https://docs.meilisearch.com/reference/api/settings.html)などのインデックス検索設定をあらかじめ定義しておく必要があります。

フィルタリング可能な属性とは、Scoutの`where`メソッドを呼び出す際にフィルタリングする予定の属性であり、ソート可能な属性とは、Scoutの`orderBy`メソッドを呼び出す際にソートする予定の属性のことです。インデックスの設定を行うには、アプリケーションの`scout`設定ファイルにある、`meilisearch`設定項目の`index-settings`部分を調整します。

```php
use App\Models\User;
use App\Models\Flight;

'meilisearch' => [
    'host' => env('MEILISEARCH_HOST', 'http://localhost:7700'),
    'key' => env('MEILISEARCH_KEY', null),
    'index-settings' => [
        User::class => [
            'filterableAttributes'=> ['id', 'name', 'email'],
            'sortableAttributes' => ['created_at'],
            // その他の設定項目…
        ],
        Flight::class => [
            'filterableAttributes'=> ['id', 'destination'],
            'sortableAttributes' => ['updated_at'],
        ],
    ],
],
```

インデックスの基盤となるモデルがソフトデリート可能で、かつ`index-settings`配列に含まれていれば、Scoutは自動的にそのインデックスのソフトデリートモデルに対するフィルタリングをサポートします。もし、ソフトデリート可能なモデルのインデックスに対して定義すべきフィルタリングやソート可能な属性がなければ、そのモデルに対し、`index-settings`配列へ空のエントリを追加するだけでよいでしょう。

```php
'index-settings' => [
    Flight::class => []
],
```

アプリケーションのインデックス設定後に、`scout:sync-index-settings` Artisanコマンドを呼び出す必要があります。このコマンドは、現在設定しているインデックス設定をMeilisearchに通知します。このコマンドをデプロイプロセスの一部とすると便利です。

```shell
php artisan scout:sync-index-settings
```

<a name="meilisearch-semantic-and-hybrid-search"></a>
#### セマンティック検索とハイブリッド検索

Meilisearchでセマンティック検索またはハイブリッド検索を使用するには、インデックス設定でエンベッダを設定し、各検索可能モデルの埋め込み設定を行ってください。

```php
'meilisearch' => [
    // ...
    'index-settings' => [
        Article::class => [
            'embedders' => [
                'default' => [
                    'source' => 'userProvided',
                    'dimensions' => 1536,
                ],
            ],
        ],
    ],
    'model-settings' => [
        Article::class => [
            'embedding' => [
                'embedder' => 'default',
                'dimensions' => 1536,
            ],
        ],
    ],
],
```

モデルの`toSearchableEmbedding`メソッドは、Scoutが[Laravel AI SDK](/docs/{{version}}/ai-sdk)を使用して埋め込むソーステキスト、または事前に計算した埋め込み配列を返します。設定を更新した後は、`scout:sync-index-settings`コマンドを実行してください。

代わりに、埋め込み`driver`を`meilisearch`に設定することで、Meilisearchのネイティブ埋め込みを使用できます。このモードでは、Meilisearchが設定済みのエンベッダーを使用してドキュメントとクエリの埋め込みを生成するため、`dimensions`オプションと`toSearchableEmbedding`メソッドは必要ありません。

```php
'meilisearch' => [
    'index-settings' => [
        Article::class => [
            'embedders' => [
                'default' => [
                    'source' => 'openAi',
                    'apiKey' => env('OPENAI_API_KEY'),
                    'model' => 'text-embedding-3-small',
                    'documentTemplate' => 'An article titled {{ doc.title }}: {{ doc.body }}',
                ],
            ],
        ],
    ],
    'model-settings' => [
        Article::class => [
            'embedding' => [
                'embedder' => 'default',
                'driver' => 'meilisearch',
            ],
        ],
    ],
],
```

ネイティブ埋め込みを使用する場合、Scoutはインデックス対象のドキュメントにベクトルを生成したり追加したりしません。ただし、`vector`検索オプションを使えば、事前に計算したクエリベクトルを引き続き指定できます。他のインデックス設定と同様に、埋め込みモデルの設定を更新した後に、`scout:sync-index-settings`コマンドを実行してください。

利用可能な埋め込みソースとそのオプションの詳細は、[Meilisearchハイブリッド検索のドキュメント](https://www.meilisearch.com/docs/capabilities/hybrid_search/getting_started)を参照してください。

<a name="meilisearch-data-types"></a>
#### Searchableデータタイプ

Meilisearchは、正しい型のデータに対してのみフィルタ操作（`>`、`<`など）を実行します。Searchableデータをカスタマイズする際は、数値が正しい型にキャストされていることを確認してください。

```php
public function toSearchableArray()
{
    return [
        'id' => (int) $this->id,
        'name' => $this->name,
        'price' => (float) $this->price,
    ];
}
```

<a name="typesense-configuration"></a>
### Typesense

<a name="typesense-searchable-data"></a>
#### Searchableデータの準備

Typesenseを使用する場合、Searchableモデルは、モデルの主キーを文字列に、作成日をUNIXタイムスタンプにキャストする`toSearchableArray`メソッドを定義する必要があります。

```php
/**
 * モデルのインデックス可能なデータ配列の取得
 *
 * @return array<string, mixed>
 */
public function toSearchableArray(): array
{
    return array_merge($this->toArray(),[
        'id' => (string) $this->id,
        'created_at' => $this->created_at->timestamp,
    ]);
}
```

また、アプリケーションの`config/scout.php`ファイルで、Typesenseコレクションスキーマを定義する必要もあります。コレクションスキーマは、Typesenseを介して検索可能な各フィールドのデータ型を記述します。利用可能なすべてのスキーマオプションの詳細については、[Typesenseドキュメント](https://typesense.org/docs/latest/api/collections.html#schema-parameters)を参照してください。

定義した後にTypesenseコレクションのスキーマを変更する必要がある場合は、`scout:flush`と`scout:import`を実行して既存のすべてのインデックス付きデータを削除し、スキーマを再作成できます。または、TypesenseのAPIを使用して、インデックス付きデータを削除せずにコレクションのスキーマを変更することもできます。

Searchableモデルがソフトデリート可能な場合は、アプリケーションの`config/scout.php`設定ファイル内のモデルに対応するTypesenseスキーマに`__soft_deleted`フィールドを定義する必要があります。

```php
User::class => [
    'collection-schema' => [
        'fields' => [
            // ...
            [
                'name' => '__soft_deleted',
                'type' => 'int32',
                'optional' => true,
            ],
        ],
    ],
],
```

<a name="typesense-embeddings"></a>
#### 埋め込み

セマンティック検索とハイブリッド検索を有効にするには、モデルのTypesense設定で`embedding`設定とベクトルフィールドを定義します。デフォルトでScoutは、埋め込みの生成に[Laravel AI SDK](/docs/{{version}}/ai-sdk)を使用します。

```php
use App\Models\Article;

'model-settings' => [
    Article::class => [
        'collection-schema' => [
            'fields' => [
                ['name' => 'title', 'type' => 'string'],
                ['name' => 'embedding', 'type' => 'float[]', 'num_dim' => 1536],
            ],
        ],
        'search-parameters' => ['query_by' => 'title'],
        'embedding' => [
            'attribute' => 'embedding',
            'dimensions' => 1536,
        ],
    ],
],
```

モデルの`toSearchableEmbedding`メソッドは、Scoutが埋め込むソーステキスト、または事前に計算した埋め込み配列を返す必要があります。

```php
public function toSearchableEmbedding(): string|array
{
    return $this->title.' '.$this->body;
}
```

<a name="typesense-dynamic-search-parameters"></a>
#### 動的検索パラメータ

Typesenseでは、`options`メソッドを使用して検索操作を実行する際に、[検索パラメータ](https://typesense.org/docs/latest/api/search.html#search-parameters)を動的に変更できます。

```php
use App\Models\Todo;

Todo::search('Groceries')->options([
    'query_by' => 'title, description'
])->get();
```

<a name="turbopuffer-configuration"></a>
### Turbopuffer

Turbopufferは、各モデルのスキーマとSearchable属性を必要とします。`scout`設定ファイル内の`turbopuffer`設定の`model-settings`配列でこれらを定義してください。

```php
use App\Models\Article;

'turbopuffer' => [
    // ...
    'model-settings' => [
        Article::class => [
            'searchable-attributes' => [
                'title' => 3,
                'body' => 1,
            ],
            'schema' => [
                'title' => ['type' => 'string', 'full_text_search' => true],
                'body' => ['type' => 'string', 'full_text_search' => true],
                'status' => ['type' => 'string'],
            ],
        ],
    ],
],
```

`searchable-attributes`に割り当てた数値は、相対的なBM25の重みです。上記の例では、記事タイトルのマッチは、本文のマッチの3倍のスコアを付与します。

セマンティック検索とハイブリッド検索を有効にするには、モデルの設定に`embedding`設定とベクトルスキーマを追加します。

```php
'turbopuffer' => [
    // ...
    'model-settings' => [
        Article::class => [
            'searchable-attributes' => [
                'title' => 3,
                'body' => 1,
            ],
            'embedding' => [
                'attribute' => 'embedding',
                'dimensions' => 1536,
            ],
            'schema' => [
                'title' => ['type' => 'string', 'full_text_search' => true],
                'body' => ['type' => 'string', 'full_text_search' => true],
                'embedding' => ['type' => '[1536]f32', 'ann' => true],
            ],
        ],
    ],
],
```

モデルの`toSearchableEmbedding`メソッドは、Scoutが埋め込むソーステキスト、または事前に計算した埋め込み配列を返す必要があります。Scoutは[Laravel AI SDK](/docs/{{version}}/ai-sdk)を使用してソーステキストの埋め込みを生成します。

または、Laravel AI SDKをインストールしたり、`toSearchableEmbedding`メソッドを定義したりせずに、Turbopufferネイティブの埋め込みを使用することもできます。埋め込みドライバを`turbopuffer`に設定し、検索可能なソース属性で`embed`スキーマを設定します。

```php
'embedding' => [
    'driver' => 'turbopuffer',
    'attribute' => 'embedding_text',
],

'schema' => [
    // ...
    'embedding_text' => [
        'type' => 'string',
        'embed' => [
            'model' => 'voyage/voyage-4',
            'dimensions' => 1024,
            'attribute' => 'embedding',
        ],
    ],
],
```

ソース属性は、モデルの`toSearchableArray`出力に含める必要があります。

<a name="indexing"></a>
## サードパーティエンジンインデックス

> [!NOTE]
> このセクションで説明するインデックス機能は、主にサードパーティエンジン（Algolia、Meilisearch、Typesense、Turbopuffer）を使用する場合に関連します。データベースエンジンはデータベーステーブルを直接検索するため、手作業でのインデックス管理は不要です。

<a name="batch-import"></a>
### バッチ取り込み

Scoutを既存のプロジェクトにインストールする場合は、インデックスへインポートする必要のあるデータベースレコードがすでに存在している可能性があります。Scoutは、既存のすべてのレコードを検索インデックスにインポートするために使用できる`scout:import` Artisanコマンドを提供しています。

```shell
php artisan scout:import "App\Models\Post"
```

`scout:queue-import`コマンドは[キュー投入ジョブ](/docs/{{version}}/queues)を使用して既存レコードを全てインポートするために使用します。

```shell
php artisan scout:queue-import "App\Models\Post" --chunk=500
```

`flush`コマンドは、検索インデックスからモデルの全レコードを削除するために使用します。

```shell
php artisan scout:flush "App\Models\Post"
```

<a name="modifying-the-import-query"></a>
#### インポートクエリの変更

バッチインポートで全モデルを取得するために使用されるクエリを変更する場合は、モデルに`makeAllSearchableUsing`メソッドを定義してください。これはモデルをインポートする前に、必要になる可能性のあるイエガーリレーションの読み込みを追加するのに最適な場所です。

```php
use Illuminate\Database\Eloquent\Builder;

/**
 * 全モデルを検索可能にするときの、モデル取得に使用するクエリを変更
 */
protected function makeAllSearchableUsing(Builder $query): Builder
{
    return $query->with('author');
}
```

> [!WARNING]
> キューを使用してモデルを一括インポートする場合、`makeAllSearchableUsing`メソッドで事前に読み込んだリレーションは、ジョブの処理時に[全体を再取得する](/docs/{{version}}/queues#handling-relationships)ため、それらに適用した制約を失います。リレーションに制約を付ける必要がある場合は、代わりに、ジョブ内で実行する[`makeSearchableUsing`](#modifying-records-before-importing)メソッドで事前に読み込んでください。

<a name="adding-records"></a>
### レコード追加

モデルに`Laravel\Scout\Searchable`トレイトを追加したら、モデルインスタンスを`保存`または`作成`するだけで、検索インデックスに自動的に追加されます。[キューを使用](#queueing)するようにScoutを設定した場合、この操作はキューワーカによってバックグラウンドで実行されます。

```php
use App\Models\Order;

$order = new Order;

// ...

$order->save();
```

<a name="adding-records-via-query"></a>
#### クエリによるレコード追加

Eloquentクエリを介してモデルのコレクションを検索インデックスに追加する場合は、`searchable`メソッドをEloquentクエリにチェーンできます。`searchable`メソッドはクエリの[結果をチャンク](/docs/{{version}}/eloquent#chunking-results)し、レコードを検索インデックスに追加します。繰り返しますが、キューを使用するようにScoutを設定した場合、すべてのチャンクはキューワーカによってバックグラウンドでインポートされます。

```php
use App\Models\Order;

Order::where('price', '>', 100)->searchable();
```

Eloquentリレーションインスタンスで `searchable`メソッドを呼び出すこともできます。

```php
$user->orders()->searchable();
```

または、メモリ内にEloquentモデルのコレクションが既にある場合は、コレクションインスタンスで`searchable`メソッドを呼び出して、モデルインスタンスを対応するインデックスに追加できます。

```php
$orders->searchable();
```

> [!NOTE]
> `searchable`メソッドは、「アップサート（upsert）」操作と考えるられます。つまり、モデルレコードがすでにインデックスに含まれている場合は、更新され、検索インデックスに存在しない場合は追加されます。

<a name="updating-records"></a>
### レコード更新

検索可能モデルを更新するには、モデルインスタンスのプロパティを更新し、`save`でモデルをデータベースへ保存します。Scoutは自動的に変更を検索インデックスへ保存します。

```php
use App\Models\Order;

$order = Order::find(1);

// 注文の更新処理…

$order->save();
```

Eloquentクエリインスタンスで`searchable`メソッドを呼び出して、モデルのコレクションを更新することもできます。モデルが検索インデックスに存在しない場合は作成されます。

```php
Order::where('price', '>', 100)->searchable();
```

リレーションシップ内のすべてのモデルの検索インデックスレコードを更新する場合は、リレーションシップインスタンスで`searchable`を呼び出すことができます。

```php
$user->orders()->searchable();
```

または、メモリ内にEloquentモデルのコレクションが既にある場合は、コレクションインスタンスで`searchable`メソッドを呼び出して、対応するインデックスのモデルインスタンスを更新できます。

```php
$orders->searchable();
```

<a name="modifying-records-before-importing"></a>
#### インポート前のレコードの変更

時には検索可能にする前に、モデルのコレクションを準備する必要が起きる場合があります。例えば、関連するデータを効率よく検索インデックスに追加するため、リレーションをEagerロードしたいと思うでしょう。これを実現するには、対応するモデル上に、`makeSearchableUsing`メソッドを定義します：

```php
use Illuminate\Database\Eloquent\Collection;

/**
 * 検索可能なモデルのコレクションを変更する
 */
public function makeSearchableUsing(Collection $models): Collection
{
    return $models->load('author');
}
```

<a name="conditionally-updating-the-search-index"></a>
#### 検索インデックスの条件付き更新

Scoutはデフォルトで、どの属性が変更されたかに関わらず、更新されたモデルを再インデックスします。この動作をカスタマイズしたい場合は、モデルに`searchIndexShouldBeUpdated`メソッドを定義してください。

```php
/**
 * 検索インデックスを更新すべきか判断
 */
public function searchIndexShouldBeUpdated(): bool
{
    return $this->wasRecentlyCreated || $this->wasChanged(['title', 'body']);
}
```

<a name="removing-records"></a>
### レコード削除

インデックスからレコードを削除するには、データベースからモデルを`delete`するだけです。これは、[ソフトデリート](/docs/{{version}}/eloquent#soft-deleting)モデルを使用している場合でも実行できます。

```php
use App\Models\Order;

$order = Order::find(1);

$order->delete();
```

レコードを削除する前にモデルを取得したくない場合は、Eloquentクエリインスタンスで`unsearchable`メソッドを使用できます。

```php
Order::where('price', '>', 100)->unsearchable();
```

リレーション内のすべてのモデルの検索インデックスレコードを削除する場合は、リレーションインスタンスで`unsearchable`を呼び出してください。

```php
$user->orders()->unsearchable();
```

または、メモリ内にEloquentモデルのコレクションが既にある場合は、コレクションインスタンスで`unsearchable`メソッドを呼び出して、対応するインデックスからモデルインスタンスを削除できます。

```php
$orders->unsearchable();
```

すべてのモデルレコードを対応するインデックスから削除するには、`removeAllFromSearch`メソッドを呼び出します。

```php
Order::removeAllFromSearch();
```

<a name="pausing-indexing"></a>
### インデックスの一時停止

モデルデータを検索インデックスに同期せずに、モデルに対してEloquent操作のバッチを実行する必要がある場合があります。これは、`withoutSyncingToSearch`メソッドを使用して行うことができます。このメソッドは、すぐに実行される単一のクロージャを引数に取ります。クロージャ内で発行するモデル操作は、モデルのインデックスに同期されません。

```php
use App\Models\Order;

Order::withoutSyncingToSearch(function () {
    // モデルアクションを実行…
});
```

<a name="conditionally-searchable-model-instances"></a>
### 条件付き検索可能モデルインスタンス

特定の条件下でのみ、モデルを検索可能にする必要がある場合も起きるでしょう。たとえば、`App\Models\Post`モデルが、"draft"か"published"の２つのうち、どちらか１つの状態を取ると想像してください。「公開済み:published」のポストのみ検索可能にする必要があります。これを実現するには、モデルに`shouldBeSearchable`メソッドを定義してください。

```php
/**
 * モデルを検索可能にするかの判断
 */
public function shouldBeSearchable(): bool
{
    return $this->isPublished();
}
```

`shouldBeSearchable`メソッドは、`save`および`create`メソッド、クエリ、またはリレーションを通してモデルを操作する場合にのみ適用されます。`searchable`メソッドを使用してモデルまたはコレクションを直接検索可能にすると、`shouldBeSearchable`メソッドの結果が上書きされます。

> [!WARNING]
> 検索可能なデータは常にデータベースへ保存されるため、`shouldBeSearchable`メソッドはScoutの「データベース」エンジンを使用する際には適用されません。データベースエンジン使用時に同様の動作をさせるには、代わりに[WHERE句](#where-clauses)を使用する必要があります。

<a name="searching"></a>
## 検索

`search`メソッドにより、モデルの検索を開始しましょう。`search`メソッドはモデルを検索するために使用する文字列だけを引数に指定します。`get`メソッドを検索クエリにチェーンし、指定した検索クエリに一致するEloquentモデルを取得できます。

```php
use App\Models\Order;

$orders = Order::search('Star Trek')->get();
```

Scoutの検索ではEloquentモデルのコレクションが返されるため、ルートやコントローラから直接結果を返せば、自動的にJSONへ変換されます。

```php
use App\Models\Order;
use Illuminate\Http\Request;

Route::get('/search', function (Request $request) {
    return Order::search($request->search)->get();
});
```

Eloquentモデルへ変換する前に素の検索結果を取得したい場合は、`raw`メソッドを使用できます。

```php
$orders = Order::search('Star Trek')->raw();
```

<a name="semantic-search"></a>
### セマンティック検索

データベース、Meilisearch、Typesense、Turbopufferエンジンは、クエリの意味に基づいてレコードを照合するセマンティック検索をサポートしています。Scoutが埋め込みを生成する場合、セマンティック検索とハイブリッド検索には[Laravel AI SDK](/docs/{{version}}/ai-sdk)が必要です。[Typesenseのネイティブ埋め込み](#typesense-embeddings)、[Turbopufferのネイティブ埋め込み](#turbopuffer-configuration)と事前に計算したクエリベクトルは、Laravel AI SDKを必要としません。

選択したエンジンの埋め込みを設定した後、検索クエリで`semantic`メソッドを呼び出します。

```php
$articles = Article::search('staying cool in the summer')
    ->semantic()
    ->get();
```

選択したエンジンでサポートしている場合は、最小類似度のしきい値を指定できます。

```php
$articles = Article::search('renewable energy storage')
    ->semantic(minSimilarity: 0.6)
    ->get();
```

フルテキスト検索とセマンティック検索を組み合わせるには、`hybrid`メソッドを使用します。最初の２つの引数は、テキストとセマンティックの結果の相対的な重みを制御します。

```php
$articles = Article::search('renewable energy storage')
    ->hybrid(textWeight: 1, semanticWeight: 2)
    ->get();
```

<a name="custom-indexes"></a>
#### カスタムインデックス

サードパーティエンジンを使用して検索する場合、検索クエリは通常、モデルの[searchableAs](#configuring-model-indexes)メソッドで指定するインデックスに対して実行されます。ただし、`within`メソッドを使用して、代わりに検索する必要があるカスタムインデックスを指定できます。

```php
$orders = Order::search('Star Trek')
    ->within('tv_shows_popularity_desc')
    ->get();
```

<a name="where-clauses"></a>
### Where節

Scoutでは、検索クエリに「where」節を追加できます。例えば、基本的な一致チェックは、オーナーIDで検索クエリのスコープを絞り込むのに便利です。

```php
use App\Models\Order;

$orders = Order::search('Star Trek')->where('user_id', 1)->get();
```

さらに、より高度なクエリを構築するために、`=`、`!=`、`<`、`>`、`>=`、`<=`の比較オペレータも使用できます。

```php
Order::search('Star Trek')
  ->where('status', '=', 'completed')
  ->where('is_refunded', '!=', true)
  ->where('total_price', '>', 100)
  ->where('shipping_cost', '<', 20)
  ->where('discount_percent', '>=', 10)
  ->where('item_count', '<=', 5)
  ->get();
```

さらに、`whereIn`メソッドを使うと、指定カラムの値が指定した配列内に含まれていることを確認できます。

```php
$orders = Order::search('Star Trek')->whereIn(
    'status', ['open', 'paid']
)->get();
```

`whereNotIn`メソッドは、指定カラムの値が指定した配列に含まれないことを確認します。

```php
$orders = Order::search('Star Trek')->whereNotIn(
    'status', ['closed']
)->get();
```

> [!WARNING]
> アプリケーションでMeilisearchを使用している場合、Scoutの"where"句を利用する前に、アプリケーションの[filterable属性](#meilisearch-index-settings)を設定する必要があります。

<a name="customizing-the-eloquent-results-query"></a>
#### Eloquent結果クエリのカスタマイズ

Scoutがアプリケーションの検索エンジンから一致するEloquentモデルのリストを取得した後、Eloquentを使用して主キーによりすべての一致するモデルを取得します。`query`メソッドを呼び出すことで、このクエリをカスタマイズできます。`query`メソッドは、Eloquentクエリビルダインスタンスを引数にするクロージャを引数に取ります。

```php
use App\Models\Order;
use Illuminate\Database\Eloquent\Builder;

$orders = Order::search('Star Trek')
    ->query(fn (Builder $query) => $query->with('invoices'))
    ->get();
```

サードパーティエンジンを使用する場合、このコールバックは関連するモデルが検索エンジンからすでに取得された後に呼び出されるため、結果の「フィルタリング」には使用しないでください。代わりに[Scoutのwhere句](#where-clauses)を使用してください。ただし、データベースエンジンを使用する場合、`query`メソッドの制約はデータベースクエリに直接適用されるため、フィルタリングにも使用できます。

<a name="pagination"></a>
### ペジネーション

モデルのコレクションを取得することに加えて、`paginate`メソッドを使用して検索結果をページ分割することができます。このメソッドは、[従来のEloquentクエリをペジネーションする](/docs/{{version}}/pagination)場合と同じように、`Illuminate\Pagination\LengthAwarePaginator`インスタンスを返します。

```php
use App\Models\Order;

$orders = Order::search('Star Trek')->paginate();
```

`paginate`メソッドの第１引数として、各ページごとに取得したいモデル数を指定します。

```php
$orders = Order::search('Star Trek')->paginate(15);
```

データベースエンジンを使用する場合、`simplePaginate`メソッドも使用できます。ページ番号を表示するために一致するレコードの総数を取得する`paginate`とは異なり、`simplePaginate`は現在のページ以降にさらに結果があるかどうかのみを判断します。これにより、「前へ」と「次へ」のリンクのみが必要な大規模なデータセットに対してより効率的になります。

```php
$orders = Order::search('Star Trek')->simplePaginate(15);
```

結果が取得できたら、通常のEloquentクエリのペジネーションと同様に、結果を表示し、[Blade](/docs/{{version}}/blade)を使用してページリンクをレンダできます。

```html
<div class="container">
    @foreach ($orders as $order)
        {{ $order->price }}
    @endforeach
</div>

{{ $orders->links() }}
```

もちろん、ペジネーションの結果をJSONとして取得したい場合は、ルートまたはコントローラから直接ペジネータインスタンスを返すことができます。

```php
use App\Models\Order;
use Illuminate\Http\Request;

Route::get('/orders', function (Request $request) {
    return Order::search($request->input('query'))->paginate(15);
});
```

> [!WARNING]
> 検索エンジンはEloquentモデルのグローバルスコープ定義を認識しないため、Scoutのペジネーションを利用するアプリケーションではグローバルスコープを使うべきでありません。それでも、Scoutにより検索する場合は、グローバルスコープの制約を再作成する必要があります。

<a name="soft-deleting"></a>
### ソフトデリート

インデックス付きのモデルが[ソフトデリート](/docs/{{version}}/eloquent#soft-deleting)され、ソフトデリート済みのモデルをサーチする必要がある場合、`config/scout.php`設定ファイルの`soft_delete`オプションを`true`に設定してください。

```php
'soft_delete' => true,
```

この設定オプションを`true`にすると、Scoutは検索インデックスからソフトデリートされたモデルを削除しません。代わりに、インデックスされたレコードへ、隠し`__soft_deleted`属性をセットします。これにより、検索時にソフトデリート済みレコードを取得するために、`withTrashed`や`onlyTrashed`メソッドがつかえます。

```php
use App\Models\Order;

// 結果の取得時に、削除済みレコードも含める
$orders = Order::search('Star Trek')->withTrashed()->get();

// 結果の取得時に、削除済みレコードのみを対象とする
$orders = Order::search('Star Trek')->onlyTrashed()->get();
```

> [!NOTE]
> ソフトデリートされたモデルが、`forceDelete`により完全に削除されると、Scoutは自動的に検索インデックスから削除します。

<a name="customizing-engine-searches"></a>
### エンジンの検索のカスタマイズ

エンジンの検索動作の高度なカスタマイズを実行する必要がある場合は、 `search`メソッドの２番目の引数にクロージャを渡せます。たとえば、このコールバックを使用して、検索クエリがAlgoliaに渡される前に、地理的位置データを検索オプションに追加できます。

```php
use Algolia\AlgoliaSearch\SearchIndex;
use App\Models\Order;

Order::search(
    'Star Trek',
    function (SearchIndex $algolia, string $query, array $options) {
        $options['body']['query']['bool']['filter']['geo_distance'] = [
            'distance' => '1000km',
            'location' => ['lat' => 36, 'lon' => 111],
        ];

        return $algolia->search($query, $options);
    }
)->get();
```

<a name="custom-engines"></a>
## カスタムエンジン

<a name="writing-the-engine"></a>
#### エンジンのプログラミング

組み込みのScout検索エンジンがニーズに合わない場合、独自のカスタムエンジンを書き、Scoutへ登録してください。エンジンは、`Laravel\Scout\Engines\Engine`抽象クラスを拡張してください。この抽象クラスは、カスタムエンジンが実装する必要のある、８つのメソッドを持っています。

```php
use Laravel\Scout\Builder;

abstract public function update($models);
abstract public function delete($models);
abstract public function search(Builder $builder);
abstract public function paginate(Builder $builder, $perPage, $page);
abstract public function mapIds($results);
abstract public function map(Builder $builder, $results, $model);
abstract public function getTotalCount($results);
abstract public function flush($model);
```

これらのメソッドの実装をレビューするために、`Laravel\Scout\Engines\AlgoliaEngine`クラスが役に立つでしょう。このクラスは独自エンジンで、各メソッドをどのように実装すればよいかの、良い取り掛かりになるでしょう。

<a name="registering-the-engine"></a>
#### エンジンの登録

カスタムエンジンを作成したら、Scoutエンジンマネージャの`extend`メソッドを使用してScoutへ登録します。Scoutのエンジンマネージャは、Laravelサービスコンテナが依存解決できます。`App\Providers\AppServiceProvider`クラスの`boot`メソッドまたはアプリケーションが使用している他のサービスプロバイダから`extend`メソッドを呼び出せます。

```php
use App\ScoutExtensions\MySqlSearchEngine;
use Laravel\Scout\EngineManager;

/**
 * 全アプリケーションサービスの初期起動処理
 */
public function boot(): void
{
    resolve(EngineManager::class)->extend('mysql', function () {
        return new MySqlSearchEngine;
    });
}
```

エンジンを登録したら、アプリケーションの`config/scout.php`設定ファイルでデフォルトのスカウト`driver`として指定できます。

```php
'driver' => 'mysql',
```
