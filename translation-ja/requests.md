# HTTPリクエスト

- [イントロダクション](#introduction)
- [リクエストの操作](#interacting-with-the-request)
    - [リクエストへのアクセス](#accessing-the-request)
    - [リクエストパスとホスト、メソッド](#request-path-and-method)
    - [リクエストヘッダ](#request-headers)
    - [リクエストIPアドレス](#request-ip-address)
    - [コンテントネゴシエーション](#content-negotiation)
    - [PSR-7リクエスト](#psr7-requests)
- [入力](#input)
    - [入力の取得](#retrieving-input)
    - [入力の存在](#input-presence)
    - [追加入力のマージ](#merging-additional-input)
    - [直前の入力](#old-input)
    - [クッキー](#cookies)
    - [入力のトリムと正規化](#input-trimming-and-normalization)
- [ファイル](#files)
    - [アップロード済みファイルの取得](#retrieving-uploaded-files)
    - [アップロード済みファイルの保存](#storing-uploaded-files)
- [信頼するプロキシの設定](#configuring-trusted-proxies)
- [信頼するホストの設定](#configuring-trusted-hosts)

<a name="introduction"></a>
## イントロダクション

Laravelの`Illuminate\Http\Request`クラスは、アプリケーションが処理している現在のHTTPリクエストを操作し、リクエストとともに送信される入力、クッキー、およびファイルを取得するオブジェクト指向の手段を提供しています。

<a name="interacting-with-the-request"></a>
## リクエストの操作

<a name="accessing-the-request"></a>
### リクエストへのアクセス

依存注入を使い、現在のHTTPリクエストのインスタンスを取得するには、ルートクロージャまたはコントローラメソッドで`Illuminate\Http\Request`クラスをタイプヒントする必要があります。受信リクエストインスタンスは、Laravel[サービスコンテナ](/docs/{{version}}/container)により自動的に依存注入されます。

```php
<?php

namespace App\Http\Controllers;

use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;

class UserController extends Controller
{
    /**
     * 新しいユーザーを保存
     */
    public function store(Request $request): RedirectResponse
    {
        $name = $request->input('name');

        // ユーザーの保存処理…

        return redirect('/users');
    }
}
```

前述のように、ルートクロージャで`Illuminate\Http\Request`クラスをタイプヒントすることもできます。サービスコンテナは、実行時に受信リクエストをクロージャへ自動で依存挿入します。

```php
use Illuminate\Http\Request;

Route::get('/', function (Request $request) {
    // ...
});
```

<a name="dependency-injection-route-parameters"></a>
#### 依存注入とルートパラメータ

コントローラメソッドがルートパラメータからの入力も期待している場合は、他の依存関係の後にルートパラメータをリストする必要があります。たとえば、ルートが次のように定義されているとしましょう。

```php
use App\Http\Controllers\UserController;

Route::put('/user/{id}', [UserController::class, 'update']);
```

以下のようにコントローラメソッドを定義することで、`Illuminate\Http\Request`をタイプヒントし、`id`ルートパラメータにアクセスできます。

```php
<?php

namespace App\Http\Controllers;

use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;

class UserController extends Controller
{
    /**
     * 指定ユーザーを更新
     */
    public function update(Request $request, string $id): RedirectResponse
    {
        // ユーザーの更新処理…

        return redirect('/users');
    }
}
```

<a name="request-path-and-method"></a>
### リクエストパスとホスト、メソッド

`Illuminate\Http\Request`インスタンスは、`Symfony\Component\HttpFoundation\Request`クラスを拡張し、受信HTTPリクエストを調べるためのさまざまなメソッドを提供しています。以下では、もっとも重要なメソッドからいくつか説明します。

<a name="retrieving-the-request-path"></a>
#### リクエストパスの取得

`path`メソッドはリクエストのパス情報を返します。ですから、受信リクエストが`http://example.com/foo/bar`をターゲットにしている場合、`path`メソッドは`foo/bar`を返します。

```php
$uri = $request->path();
```

<a name="inspecting-the-request-path"></a>
#### リクエストパス／ルートの検査

`is`メソッドを使用すると、受信リクエストパスが特定のパターンに一致することを判定できます。このメソッドでは、ワイルドカードとして`*`文字を使用できます。

```php
if ($request->is('admin/*')) {
    // ...
}
```

`routeIs`メソッドを使用して、受信リクエストが[名前付きルート](/docs/{{version}}/routing#named-routes)に一致するかを判定できます。

```php
if ($request->routeIs('admin.*')) {
    // ...
}
```

<a name="retrieving-the-request-url"></a>
#### リクエストURLの取得

受信リクエストの完全なURLを取得するには、`url`または`fullUrl`メソッドを使用できます。`url`メソッドはクエリ文字列を含まないURLを返し、`fullUrl`メソッドはクエリ文字列も含みます。

```php
$url = $request->url();

$urlWithQueryString = $request->fullUrl();
```

現在のURLへクエリ文字列のデータを追加したい場合は、`fullUrlWithQuery`メソッドを呼び出します。このメソッドは、与えられたクエリ文字列変数の配列を現在のクエリ文字列にマージします。

```php
$request->fullUrlWithQuery(['type' => 'phone']);
```

指定されたクエリ文字列パラメータなしの、現在のURLを取得したい場合は、`fullUrlWithoutQuery`メソッドを利用します。

```php
$request->fullUrlWithoutQuery(['type']);
```

<a name="retrieving-the-request-host"></a>
#### リクエストホストの取得

`host`、`httpHost`、`schemeAndHttpHost`メソッドを使い、受信リクエストの「ホスト」を取得できます。

```php
// http://localhost:8000
$request->host(); // localhost
$request->httpHost(); // localhost:8000
$request->schemeAndHttpHost(); // http://localhost:8000
```

<a name="retrieving-the-request-method"></a>
#### リクエストメソッドの取得

`method`メソッドは、リクエストのHTTP動詞を返します。`isMethod`メソッドを使用して、HTTP動詞が特定の文字列と一致するか判定できます。

```php
$method = $request->method();

if ($request->isMethod('post')) {
    // ...
}
```

<a name="request-headers"></a>
### リクエストヘッダ

`header`メソッドを使用して、`Illuminate\Http\Request`インスタンスからリクエストヘッダを取得できます。リクエストにヘッダが存在しない場合、`null`を返します。ただし、`header`メソッドは、リクエストにヘッダが存在しない場合に返す２番目の引数をオプションとして取ります。

```php
$value = $request->header('X-Header-Name');

$value = $request->header('X-Header-Name', 'default');
```

`hasHeader`メソッドを使用して、リクエストに特定のヘッダが含まれているか判定できます。

```php
if ($request->hasHeader('X-Header-Name')) {
    // ...
}
```

`Authorization` ヘッダからベアラートークンを取得するには、便利な `bearerToken` メソッドを使用できます。トークンが存在しない場合は、`null`を返します。

```php
$token = $request->bearerToken();
```

<a name="request-ip-address"></a>
### リクエストIPアドレス

`ip`メソッドを使用して、アプリケーションにリクエストを送信したクライアントのIPアドレスを取得できます。

```php
$ipAddress = $request->ip();
```

プロキシによって転送された、すべてのクライアントIPアドレスを含むIPアドレスの配列を取得したい場合は、`ips`メソッドを使用してください。「元（original）」のクライアントIPアドレスは配列の最後になります。

```php
$ipAddresses = $request->ips();
```

一般的に、IPアドレスは信頼できないユーザーが制御できる入力と見なし、情報提供のみを目的として使用するべきでしょう。

<a name="content-negotiation"></a>
### コンテントネゴシエーション

Laravelは、`Accept`ヘッダを介して受信リクエストへリクエストされたコンテンツタイプを検査するメソッドをいくつか提供しています。まず、`getAcceptableContentTypes`メソッドは、リクエストが受付可能なすべてのコンテンツタイプを含む配列を返します。

```php
$contentTypes = $request->getAcceptableContentTypes();
```

`accepts`メソッドはコンテンツタイプの配列を受け入れ、いずれかのコンテンツタイプがリクエストにより受け入れられた場合は`true`を返します。それ以外の場合は、`false`が返ります。

```php
if ($request->accepts(['text/html', 'application/json'])) {
    // ...
}
```

`prefers`メソッドを使用して、特定のコンテンツタイプの配列のうち、リクエストで最も優先されるコンテンツタイプを決定できます。指定したコンテンツタイプのいずれもがリクエストで受け入れられない場合、`null`が返ります。

```php
$preferred = $request->prefers(['text/html', 'application/json']);
```

多くのアプリケーションはHTMLまたはJSONのみを提供するため、`expectsJson`メソッドを使用して、受信リクエストがJSONリクエストを期待しているかを手早く判定できます。

```php
if ($request->expectsJson()) {
    // ...
}
```

AIエージェントやMarkdownレスポンスを処理する他のクライアントへ提供する場合など、リクエストが特にMarkdownを優先しているか、あるいは他のコンテンツタイプの中でMarkdownを受け入れるかを判定する必要がある場合は、`wantsMarkdown`メソッドと`acceptsMarkdown`メソッドを使用できます。

```php
if ($request->wantsMarkdown()) {
    // クライアントが最も優先するコンテンツタイプはtext/markdown
}

if ($request->acceptsMarkdown()) {
    // クライアントはMarkdownレスポンスを受け入れる
}
```

<a name="psr7-requests"></a>
### PSR-7リクエスト

[PSR-7標準](https://www.php-fig.org/psr/psr-7/)は、リクエストとレスポンスを含むHTTPメッセージのインターフェイスを規定しています。Laravelリクエストの代わりにPSR-7リクエストのインスタンスを取得したい場合は、最初にいくつかのライブラリをインストールする必要があります。Laravelは*Symfony HTTP Message Bridge*コンポーネントを使用して、通常使用するLaravelのリクエストとレスポンスをPSR-7互換の実装に変換します。

```shell
composer require symfony/psr-http-message-bridge
composer require nyholm/psr7
```

これらのライブラリをインストールしたら、ルートクロージャまたはコントローラメソッドでリクエストインターフェイスをタイプヒントすることで、PSR-7リクエストを取得できます。

```php
use Psr\Http\Message\ServerRequestInterface;

Route::get('/', function (ServerRequestInterface $request) {
    // ...
});
```

> [!NOTE]
> ルートまたはコントローラからPSR-7レスポンスインスタンスを返すと、自動的にLaravelレスポンスインスタンスに変換され、フレームワークによって表示されます。

<a name="input"></a>
## 入力

<a name="retrieving-input"></a>
### 入力の取得

<a name="retrieving-all-input-data"></a>
#### 全入力データの取得

`all`メソッドを使用して、受信リクエストのすべての入力データを`array`として取得できます。このメソッドは、受信リクエストがHTMLフォームからのものであるか、XHRリクエストであるかに関係なく使用できます。

```php
$input = $request->all();
```

`collect`メソッドを使うと、受信リクエストのすべての入力データを[コレクション](/docs/{{version}}/collections)として取り出せます。

```php
$input = $request->collect();
```

`collect`メソッドでも、入力されたリクエストのサブセットをコレクションとして取得できます。

```php
$request->collect('users')->each(function (string $user) {
    // ...
});
```

<a name="retrieving-an-input-value"></a>
#### 単一入力値の取得

いくつかの簡単な方法を使用すれば、リクエストに使用されたHTTP動詞を気にすることなく、`Illuminate\Http\Request`インスタンスからのすべてのユーザー入力にアクセスできます。HTTP動詞に関係なく、`input`メソッドを使用してユーザー入力を取得できます。

```php
$name = $request->input('name');
```

`input`メソッドの２番目の引数としてデフォルト値を渡すことができます。指定した入力値がリクエストに存在しない場合、この値を返します。

```php
$name = $request->input('name', 'Sally');
```

配列入力を含むフォームを操作する場合は、「ドット」表記を使用して配列にアクセスします。

```php
$name = $request->input('products.0.name');

$names = $request->input('products.*.name');
```

すべての入力値を連想配列として取得するために、引数なしで`input`メソッドを呼び出せます。

```php
$input = $request->input();
```

<a name="retrieving-input-from-the-query-string"></a>
#### クエリ文字列からの入力の取得

`input`メソッドはリクエストペイロード全体(クエリ文字列を含む)から値を取得しますが、`query`メソッドはクエリ文字列からのみ値を取得します。

```php
$name = $request->query('name');
```

指定したクエリ文字列値データが存在しない場合、このメソッドの２番目の引数を返します。

```php
$name = $request->query('name', 'Helen');
```

すべてのクエリ文字列値を連想配列として取得するために、引数なしで`query`メソッドを呼び出せます。

```php
$query = $request->query();
```

<a name="retrieving-json-input-values"></a>
#### JSON入力値の取得

JSONリクエストをアプリケーションに送信する場合、リクエストの`Content-Type`ヘッダが適切に`application/json`へ設定されている限り、`input`メソッドを介してJSONデータにアクセスできます。「ドット」構文を使用して、JSON配列／オブジェクト内にネストされている値を取得することもできます。

```php
$name = $request->input('user.name');
```

<a name="retrieving-stringable-input-values"></a>
#### Stringable入力値の取得

リクエストの入力データをプリミティブな`string`として取得する代わりに、`string`メソッドを使用して、リクエストデータを [Illuminate\Support\Stringable](/docs/{{version}}/strings)のインスタンスとして取得可能です。

```php
$name = $request->string('name')->trim();
```

<a name="retrieving-integer-input-values"></a>
#### 整数入力値の取得

入力値を整数として取得するには、`integer`メソッドを使用します。このメソッドは入力値を整数にキャストしようとします。入力が存在しない場合は、指定のデフォルト値を返します。これは、特にペジネーションやその他の数値入力に便利です。

```php
$perPage = $request->integer('per_page');
```

<a name="retrieving-boolean-input-values"></a>
#### 論理入力値の取得

チェックボックスなどのHTML要素を処理する場合、アプリケーションは実際には文字列である「真の」値を受け取る可能性があります。たとえば、「true」または「on」です。使いやすいように、`boolean`メソッドを使用してこれらの値をブール値として取得できます。`boolean`メソッドは、1、"1"、true、"true"、"on"、"yes"に対して`true`を返します。他のすべての値は`false`を返します。

```php
$archived = $request->boolean('archived');
```

<a name="retrieving-input-values-strictly"></a>
#### 入力値の厳密な取得

`string`、`integer`、`float`、`boolean`メソッドは、受け取った入力をその内容にかかわらずキャストします。たとえば、`integer`メソッドは`?count=abc`を`0`へキャストし、一方で`string`メソッドは`?name[]=taylor`により、「配列を文字列へ変換しています（"Array to string conversion"）エラー」を引き起こします。入力が期待する型でない場合にデフォルト値を受け取りたい場合は、これらのメソッドへ`strict: true`を渡せます。

```php
$count = $request->integer('count', 5, strict: true);

$price = $request->float('price', strict: true);

$name = $request->string('name', 'Guest', strict: true);

$archived = $request->boolean('archived', strict: true);
```

`strict: true`を指定すると、`integer`メソッドと`float`メソッドは、入力が有効な整数または数値でない限りデフォルト値を返し、`string`メソッドは、入力が文字列または数値でない限りデフォルト値を返し、`boolean`メソッドは、入力が`1`、`true`、`on`、`yes`、`0`、`false`、`off`、`no`のいずれかでない限りデフォルト値を返します。

<a name="retrieving-array-input-values"></a>
#### 配列入力値の取得

配列を含む入力値は、`array`メソッドを使って取り出せます。このメソッドは常に入力値を配列へキャストします。リクエストに指定した名前の入力値が含まれていない場合は、空の配列が返します。

```php
$versions = $request->array('versions');
```

<a name="retrieving-date-input-values"></a>
#### データ入力値の取得

便利なように、日付や時刻を含む入力値は、`date`メソッドを用いてCarbonインスタンスとして取得できます。もし、リクエストに指定した名前の入力値が含まれていない場合は、`null`を返します。

```php
$birthday = $request->date('birthday');
```

`date`メソッドの第２、第３引数は、それぞれ日付のフォーマットとタイムゾーンを指定するために使用します。

```php
$elapsed = $request->date('elapsed', '!H:i', 'Europe/Madrid');
```

入力値が存在するがフォーマットが無効な場合は、`InvalidArgumentException`を投げます。したがって、`date`メソッドを呼び出す前に入力値をバリデーションすることを推奨します。

<a name="retrieving-interval-input-values"></a>
#### インターバル入力値の取得

期間を含む入力値は、`interval`メソッドを使用して`CarbonInterval`インスタンスとして取得します。リクエストに指定した名前の入力値が含まれていない場合、`null`を返します。

```php
$duration = $request->interval('duration');
```

入力値が数値の場合、第２引数として単位を指定します。単位には`second`、`minute`、`day`のような文字列、または`Carbon\Unit`列挙型インスタンスを指定します。

```php
use Carbon\Unit;

$timeout = $request->interval('timeout', 'second');

$delay = $request->interval('delay', Unit::Minute);
```

入力値が存在するものの形式が無効な場合は、`InvalidArgumentException`を投げます。したがって、`interval`メソッドを呼び出す前に入力をバリデーションすることをお勧めします。

<a name="retrieving-uuid-input-values"></a>
#### UUIDとULIDの入力値の取得

UUIDまたはULIDを含む入力値は、`uuid`メソッドと`ulid`メソッドで取得できます。それぞれ`Ramsey\Uuid\UuidInterface`と`Symfony\Component\Uid\Ulid`のインスタンスを返します。リクエストに指定した名前の入力値が含まれていない場合は、`null`を返します。

```php
$orderId = $request->uuid('order_id');

$eventId = $request->ulid('event_id');
```

入力値が存在していても、有効なUUIDまたはULIDでない場合は`InvalidArgumentException`を投げます。そのため、これらのメソッドを呼び出す前に入力値を検証しておくことをおすすめします。

<a name="retrieving-enum-input-values"></a>
#### Enum入力値の取得

[PHPのEnum](https://www.php.net/manual/ja/language.types.enumerations.php)に対応する入力値も、リクエストから取得することがあります。リクエストに指定した名前の入力値が含まれていない場合、あるいは入力値にマッチするenumバッキング値をそのenumが持たない場合、`null`を返します。`enum`メソッドは、入力値の名前とenumクラスを第１引数、第２引数に取ります。

```php
use App\Enums\Status;

$status = $request->enum('status', Status::class);
```

また、値がない場合や無効な場合に返す、デフォルト値を指定することもできます。

```php
$status = $request->enum('status', Status::class, Status::Pending);
```

入力値がPHPのEnumに対応する値の配列である場合は、`enums`メソッドを使用して、値の配列をEnumのインスタンスとして取得できます。

```php
use App\Enums\Product;

$products = $request->enums('products', Product::class);
```

<a name="retrieving-model-input-values"></a>
#### モデルの入力値の取得

[フォームリクエスト](/docs/{{version}}/validation#form-request-validation)を使う場合、リクエストの入力に含まれる識別子を使ってEloquentモデルを取得できます。`model`メソッドは、入力が空の場合や一致するレコードが存在しない場合に`null`を返し、一方で`modelOrFail`メソッドは`Illuminate\Database\Eloquent\ModelNotFoundException`を投げます。入力値が識別子の配列の場合は、`models`メソッドを使って一致するレコードのEloquentコレクションを取得してください。

```php
use App\Models\User;

$user = $request->model('user_id', User::class);

$user = $request->modelOrFail('user_id', User::class);

$users = $request->models('user_ids', User::class);
```

モデルクラスを省略すると、Laravelは入力キーから`_id`や`_ids`のサフィックスを取り除き、残りの名前を単数形の「パスカル」ケース形式に変換して、モデルを推測します。モデルはアプリケーションの`Models`名前空間から解決し、そのようなモデルが存在しない場合はアプリケーションのルート名前空間にフォールバックします。

```php
$user = $request->model('user_id'); // App\Models\User

$users = $request->models('user_ids'); // Collection<App\Models\User>
```

モデルを取得するために使うクエリに制約を加えるクロージャを渡すこともできます。クロージャはEloquentクエリビルダのインスタンスを受け取り、リクエスト入力からの識別子を適用する前に、その条件をグループ化します。クロージャは第２引数として渡すことも、明示的なモデルクラスの後に第３引数として渡すこともできます。

```php
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;

$user = $request->model('user_id', function (Builder $query) use ($request) {
    $query->where('team_id', $request->user()->team_id);
});

$author = $request->modelOrFail('author_id', User::class, function (Builder $query) use ($request) {
    $query->where('team_id', $request->user()->team_id);
});
```

<a name="retrieving-input-via-dynamic-properties"></a>
#### 動的プロパティを介した入力の取得

`Illuminate\Http\Request`インスタンスの動的プロパティを使用してユーザー入力にアクセスすることもできます。たとえば、アプリケーションのフォームの1つに`name`フィールドが含まれている場合、次のようにフィールドの値にアクセスできます。

```php
$name = $request->name;
```

動的プロパティを使用する場合、Laravelは最初にリクエストペイロードでパラメータの値を探します。見つからない場合、Laravelは一致したルートのパラメータの中のフィールドを検索します。

<a name="retrieving-a-portion-of-the-input-data"></a>
#### 入力データの一部の取得

入力データのサブセットを取得する必要がある場合は、`only`メソッドと`except`メソッドを使用できます。これらのメソッドは両方とも、単一の「配列」または引数の動的リストを受け入れます。

```php
$input = $request->only(['username', 'password']);

$input = $request->only('username', 'password');

$input = $request->except(['credit_card']);

$input = $request->except('credit_card');
```

> [!WARNING]
> `only`メソッドは、指定したすべてのキー／値ペアを返します。ただし、リクエスト中に存在しないキー／値ペアは返しません。

<a name="input-presence"></a>
### 入力の存在

`has`メソッドを使用して、リクエストに値が存在するかを判定できます。リクエストに値が存在する場合、`has`メソッドは`true`を返します。

```php
if ($request->has('name')) {
    // ...
}
```

配列が指定されると、`has`メソッドは、指定されたすべての値が存在するかどうかを判別します。

```php
if ($request->has(['name', 'email'])) {
    // ...
}
```

`hasAny`メソッドは、指定値のいずれかが存在すれば、`true` を返します。

```php
if ($request->hasAny(['name', 'email'])) {
    // ...
}
```

リクエストに値が存在する場合、`whenHas`メソッドは指定するクロージャを実行します。

```php
$request->whenHas('name', function (string $input) {
    // ...
});
```

`whenHas`メソッドには、指定した値がリクエストに存在しない場合に実行する２つ目のクロージャを渡せます。

```php
$request->whenHas('name', function (string $input) {
    // "name"が存在している
}, function () {
    // The "name" value is not present...
});
```

リクエストに値が存在し、空文字列でないことを判断したい場合は、`filled`メソッドを使用します。

```php
if ($request->filled('name')) {
    // ...
}
```

リクエストから値が欠落しているか、空文字列であるかを判断したい場合は、`isNotFilled`メソッドを使用します。

```php
if ($request->isNotFilled('name')) {
    // ...
}
```

配列を指定した場合は、`isNotFilled`メソッドは、指定値がすべて見つからないか空であるかを判定します。

```php
if ($request->isNotFilled(['name', 'email'])) {
    // ...
}
```

`anyFilled`メソッドは、指定値のいずれかが空文字列でなければ、`true`を返します。

```php
if ($request->anyFilled(['name', 'email'])) {
    // ...
}
```

値がリクエストに存在し、空文字列でない場合、`whenFilled`メソッドは指定したクロージャを実行します。

```php
$request->whenFilled('name', function (string $input) {
    // ...
});
```

`whenFilled`メソッドには、指定した値が空だった場合に実行する２つ目のクロージャを渡せます。

```php
$request->whenFilled('name', function (string $input) {
    // "name"の値が空でない
}, function () {
    // "name"の値が空
});
```

特定のキーがリクエストに含まれていないかを判定するには、`missing`および`whenMissing`メソッドが使用できます。

```php
if ($request->missing('name')) {
    // ...
}

$request->whenMissing('name', function () {
    // "name"の値がない
}, function () {
    // "name"が存在している
});
```

<a name="merging-additional-input"></a>
### 追加入力のマージ

リクエスト中の既存の入力データへ、追加の入力を自分でマージする必要が起きることも時にはあるでしょう。これは`merge`メソッドを使用し実現できます。指定入力キーが既にリクエストで存在している場合、`merge`メソッドへ指定したデータで上書きされます。

```php
$request->merge(['votes' => 0]);
```

`mergeIfMissing`メソッドは、リクエストの入力データ内に対応するキーがまだ存在しない場合に、入力をリクエストにマージするために使用します。

```php
$request->mergeIfMissing(['votes' => 0]);
```

<a name="old-input"></a>
### 直前の入力

Laravelは、今のリクエストから次のリクエストまで入力を保持できます。この機能は、バリデーションエラーを検出した後にフォームを再入力するときに特に便利です。ただし、Laravelの[バリデーション機能](/docs/{{version}}/validation)を使用する場合、これらのセッション入力一時保持メソッドを手作業で直接使用する必要がないかもしれません。Laravelに組み込まれているバリデーション機能のように、一時保持入力を自動で呼び出すからです。

<a name="flashing-input-to-the-session"></a>
#### セッションへ入力の一時保持

`Illuminate\Http\Request`クラスの`flash`メソッドは、[セッション](/docs/{{version}}/session)へ現在の入力を一時保持して、ユーザーがアプリケーションに次にリクエストするときに使用できるようにします。

```php
$request->flash();
```

`flashOnly`メソッドと`flashExcept`メソッドを使用して、リクエストデータのサブセットをセッションへ一時保持することもできます。これらの方法は、パスワードなどの機密情報をセッションから除外するのに役立ちます。

```php
$request->flashOnly(['username', 'email']);

$request->flashExcept('password');
```

<a name="flashing-input-then-redirecting"></a>
#### 入力を一時保持後のリダイレクト

多くの場合、セッションへ入力を一時保持してから前のページにリダイレクトする必要があるため、`withInput`メソッドを使用して、リダイレクトへ簡単にチェーンで入力の一時保持を指示できます。

```php
return redirect('/form')->withInput();

return redirect()->route('user.create')->withInput();

return redirect('/form')->withInput(
    $request->except('password')
);
```

<a name="retrieving-old-input"></a>
#### 直前の入力の取得

前のリクエストで一時保持した入力を取得するには、`Illuminate\Http\Request`のインスタンスで`old`メソッドを呼び出します。`old`メソッドは、以前に一時保持した入力データを[セッション](/docs/{{version}}/session)から取得します。

```php
$username = $request->old('username');
```

Laravelはグローバルな`old`ヘルパも提供しています。[Bladeテンプレート](/docs/{{version}}/blade)内に古い入力を表示する場合は、`old`ヘルパを使用してフォームを再入力する方が便利です。指定されたフィールドに古い入力が存在しない場合、`null`を返します。

```blade
<input type="text" name="username" value="{{ old('username') }}">
```

<a name="cookies"></a>
### クッキー

<a name="retrieving-cookies-from-requests"></a>
#### リクエストからクッキーを取得

Laravelフレームワークが作成する、すべてのクッキーは暗号化され、認証コードで署名されています。つまり、クライアントによって変更された場合、クッキーは無効と見なします。リクエストからクッキー値を取得するには、`Illuminate\Http\Request`インスタンスで`cookie`メソッドを使用します。

```php
$value = $request->cookie('name');
```

<a name="input-trimming-and-normalization"></a>
## 入力のトリムと正規化

Laravelはデフォルトで、アプリケーションのグローバルミドルウェアスタックに`Illuminate\Foundation\Http\Middleware\TrimStrings`と`Illuminate\Foundation\Http\Middleware\ConvertEmptyStringsToNull`ミドルウェアを用意してす。これらのミドルウェアは、リクエスト上の受信したすべての文字列フィールドを自動的にトリムし、空の文字列フィールドを`null`へ変換します。これにより、ルートやコントローラで正規化の心配をする必要がなくなります。

#### 入力ノーマライズの無効化

すべてのリクエストに対してこの動作を無効にしたい場合は、アプリケーションの`bootstrap/app.php`ファイルで `$middleware->remove`メソッドを呼び出し、アプリケーションのミドルウェアスタックから2つのミドルウェアを削除してください。

```php
use Illuminate\Foundation\Http\Middleware\ConvertEmptyStringsToNull;
use Illuminate\Foundation\Http\Middleware\TrimStrings;

->withMiddleware(function (Middleware $middleware): void {
    $middleware->remove([
        ConvertEmptyStringsToNull::class,
        TrimStrings::class,
    ]);
})
```

アプリケーションへのリクエストのサブセットに対して、文字列のトリミングと空文字列の変換を無効にしたい場合は、アプリケーションの`bootstrap/app.php`ファイル内で`trimStrings`と`convertEmptyStringsToNull`ミドルウェアメソッドを使用してください。どちらのメソッドもクロージャの配列を引数に取ります。クロージャは`true`または`false`を返し、入力の正規化をスキップするかを決めます。

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->convertEmptyStringsToNull(except: [
        fn (Request $request) => $request->is('admin/*'),
    ]);

    $middleware->trimStrings(except: [
        fn (Request $request) => $request->is('admin/*'),
    ]);
})
```

<a name="files"></a>
## ファイル

<a name="retrieving-uploaded-files"></a>
### アップロード済みファイルの取得

アップロードしたファイルは、`file`メソッドまたは動的プロパティを使用して`Illuminate\Http\Request`インスタンスから取得できます。`file`メソッドは`Illuminate\Http\UploadedFile`クラスのインスタンスを返します。これは、PHPの`SplFileInfo`クラスを拡張し、ファイルを操作するさまざまなメソッドを提供しています。

```php
$file = $request->file('photo');

$file = $request->photo;
```

`hasFile`メソッドを使用して、リクエストにファイルが存在するか判定できます。

```php
if ($request->hasFile('photo')) {
    // ...
}
```

アップロードしたファイルが、保存前に操作する必要のある画像である場合、`image`メソッドを使用して`Illuminate\Image\Image`インスタンスを取得できます。ファイルが存在しない場合は`null`を返します。

```php
$image = $request->image('photo');
```

画像操作に関する詳細情報は、完全な[画像操作ドキュメント](/docs/{{version}}/images)を参照してください。

<a name="validating-successful-uploads"></a>
#### 正常なアップロードのバリデーション

ファイルが存在するかどうかを判定することに加え、`isValid`メソッドによりファイルのアップロードに問題がなかったことを確認できます。

```php
if ($request->file('photo')->isValid()) {
    // ...
}
```

<a name="file-paths-extensions"></a>
#### ファイルパスと拡張子

`UploadedFile`クラスは、ファイルの完全修飾パスとその拡張子にアクセスするためのメソッドも用意しています。`extension`メソッドは、その内容に基づいてファイルの拡張子を推測しようとします。この拡張機能は、クライアントが提供した拡張子とは異なる場合があります。

```php
$path = $request->photo->path();

$extension = $request->photo->extension();
```

<a name="other-file-methods"></a>
#### その他のファイルメソッド

他にも`UploadedFile`インスタンスで利用できる様々なメソッドがあります。これらのメソッドに関する詳細な情報は、[クラスの API ドキュメント](https://github.com/symfony/symfony/blob/6.0/src/Symfony/Component/HttpFoundation/File/UploadedFile.php)を参照してください。

<a name="storing-uploaded-files"></a>
### アップロード済みファイルの保存

アップロードされたファイルを保存するには、設定済みの[ファイルシステム](/docs/{{version}}/filesystem)のいずれかを通常使用します。`UploadedFile`クラスには`store`メソッドがあり、アップロードされたファイルをディスクの１つに移動します。ディスクは、ローカルファイルシステム上の場所やAmazon S3のようなクラウドストレージの場所である可能性があります。

`store`メソッドは、ファイルシステムの設定済みルートディレクトリを基準にしてファイルを保存するパスを引数に取ります。ファイル名として機能する一意のIDが自動的に生成されるため、このパスにはファイル名を含めることはできません。

`store`メソッドは、ファイルの保存に使用するディスクの名前を第２引数にオプションとして取ります。このメソッドは、ディスクのルートを基準にしたファイルのパスを返します。

```php
$path = $request->photo->store('images');

$path = $request->photo->store('images', 's3');
```

ファイル名を自動的に生成したくない場合は、パス、ファイル名、およびディスク名を引数として受け入れる`storeAs`メソッドが使用できます。

```php
$path = $request->photo->storeAs('images', 'filename.jpg');

$path = $request->photo->storeAs('images', 'filename.jpg', 's3');
```

> [!NOTE]
> Laravelのファイルストレージの詳細は、完全な[ファイルストレージドキュメント](/docs/{{version}}/filesystem)を確認してください。

<a name="configuring-trusted-proxies"></a>
## 信頼するプロキシの設定

TLS/SSL証明書を末端とするロードバランサーの背後でアプリケーションを実行している場合、`url`ヘルパを使用するとアプリケーションがHTTPSリンクを生成しないことがあります。通常、これは、アプリケーションがポート80でロードバランサーからトラフィックを転送していて、安全なリンクを生成する必要があることを認識していないためです。

これを解決するには、Laravelアプリケーションが用意している`Illuminate\Http\Middleware\TrustProxies`ミドルウェアを有効にして、アプリケーションが信頼するロードバランサーやプロキシを手早くカスタマイズしてください。信頼するプロキシは、アプリケーションの`bootstrap/app.php`ファイルで`trustProxies`ミドルウェアメソッドを使用し指定します。

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->trustProxies(at: [
        '192.168.1.1',
        '10.0.0.0/8',
    ]);
})
```

信頼するプロキシを設定することに加え、信頼すべきプロキシヘッダを設定することもできます。

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->trustProxies(headers: Request::HEADER_X_FORWARDED_FOR |
        Request::HEADER_X_FORWARDED_HOST |
        Request::HEADER_X_FORWARDED_PORT |
        Request::HEADER_X_FORWARDED_PROTO |
        Request::HEADER_X_FORWARDED_AWS_ELB
    );
})
```

> [!NOTE]
> AWS Elastic Load Balancingを使用する場合、`headers`の値は`Request::HEADER_X_FORWARDED_AWS_ELB`である必要があります。ロードバランサが[RFC 7239](https://www.rfc-editor.org/rfc/rfc7239#section-4)にある標準の`Forwarded`ヘッダを使用している場合、`headers`の値は`Request::HEADER_FORWARDED`である必要があります。`headers`の値で使われる定数の詳細は、Symfonyの[信用するプロキシ](https://symfony.com/doc/current/deployment/proxies.html)のドキュメントを参照してください。

<a name="trusting-all-proxies"></a>
#### すべてのプロキシを信頼する

Amazon AWSまたは別の「クラウド」ロードバランサープロバイダを使用している場合、実際のバランサーのIPアドレスがわからない場合があります。この場合、`*`を使用してすべてのプロキシを信頼できます。

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->trustProxies(at: '*');
})
```

<a name="configuring-trusted-hosts"></a>
## 信頼するホストの設定

デフォルトでLaravelは、HTTPリクエストの`Host`ヘッダの内容に関わらず、受け取った全てのリクエストに応答します。また、Webリクエスト中にアプリケーションへの絶対的なURLを生成する際には、`Host`ヘッダの値が使用されます。

通常、NginxやApacheなどのウェブサーバは、指定したホスト名と一致するリクエストだけをアプリケーションに送信するように設定する必要があります。しかし、Webサーバを直接カスタマイズする権限がなく、Laravelに特定のホスト名だけに応答するように指示する必要がある場合は、アプリケーションのミドルウェア`Illuminate\Http\Middleware\TrustHosts`を有効にすることで可能です。

`TrustHosts`ミドルウェアを有効にするには、アプリケーションの`bootstrap/app.php`ファイル内で、`trustHosts`ミドルウェアメソッドを呼び出します。このメソッドの`at`引数を使用し、アプリケーションが応答すべきホスト名を指定します。ホスト名の文字列は正規表現として扱います。これ以外の`Host`ヘッダを持つ受信リクエストは拒否します。

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->trustHosts(at: ['^laravel\.test$']);
})
```

デフォルトでは、アプリケーションのURLのサブドメインからのリクエストも自動的に信頼されます。この動作を無効にしたい場合は、`subdomains`引数を使います。

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->trustHosts(at: ['^laravel\.test$'], subdomains: false);
})
```

信頼できるホストを決定するため、アプリケーションの設定ファイルやデータベースにアクセスする必要がある場合は、`at`引数へクロージャを指定できます

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->trustHosts(at: fn () => config('app.trusted_hosts'));
})
```

アプリケーション自身のホストだけを信頼すればよい場合は、`at`引数を省略できます。その場合、Laravelはアプリケーションの`app.url`設定値で定義するホストと、そのすべてのサブドメインを信頼します。

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->trustHosts(subdomains: true);
})
```

サブドメインを除き、アプリケーションの`app.url`設定値で定義するホストだけを信頼したい場合は、`subdomains`引数に`false`を渡します。

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->trustHosts(subdomains: false);
})
```
