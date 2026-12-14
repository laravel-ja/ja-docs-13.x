# HTTPテスト

- [イントロダクション](#introduction)
- [リクエストの作成](#making-requests)
    - [リクエストヘッダのカスタマイズ](#customizing-request-headers)
    - [クッキー](#cookies)
    - [セッション／認証](#session-and-authentication)
    - [レスポンスのデバッグ](#debugging-responses)
    - [例外処理](#exception-handling)
- [JSON APIのテスト](#testing-json-apis)
    - [FluentなJSONテスト](#fluent-json-testing)
- [ファイルアップロードのテスト](#testing-file-uploads)
- [ビューのテスト](#testing-views)
    - [Bladeとコンポーネントのレンダ](#rendering-blade-and-components)
- [ルートのキャッシュ](#caching-routes)
- [利用可能なアサート](#available-assertions)
    - [レスポンスのアサート](#response-assertions)
    - [認証のアサート](#authentication-assertions)
    - [バリデーションのアサート](#validation-assertions)

<a name="introduction"></a>
## イントロダクション

Laravelは、アプリケーションにHTTPリクエストを送信し、レスポンスを調べるためにスムーズに扱えるAPIを提供しています。例として、以下に定義している機能テストをご覧ください。

```php tab=Pest
<?php

test('the application returns a successful response', function () {
    $response = $this->get('/');

    $response->assertStatus(200);
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * 基本のテスト例
     */
    public function test_the_application_returns_a_successful_response(): void
    {
        $response = $this->get('/');

        $response->assertStatus(200);
    }
}
```

`get`メソッドはアプリケーションに`GET`リクエストを送信し、`assertStatus`メソッドは返えされたレスポンスに指定するHTTPステータスコードが必要であることを宣言しています。この単純なアサートに加え、Laravelはレスポンスヘッダ、コンテンツ、JSON構造などを検査するためにさまざまなアサートも用意しています。

<a name="making-requests"></a>
## リクエストの作成

アプリケーションにリクエストを送信するには、テスト内で`get`、`post`、`put`、`patch`、`delete`メソッドを呼び出してください。これらのメソッドは、実際にはアプリケーションへ「本当の」HTTPリクエストを発行しません。代わりに、ネットワークリクエスト全体が内部でシミュレートされます。

テストリクエストメソッドは、`Illuminate\Http\Response`インスタンスを返す代わりに、`Illuminate\Testing\TestResponse`のインスタンスを返します。これは、アプリケーションのレスポンスの検査を可能にする[さまざまな有用なアサート](#available-assertions)を提供します。

```php tab=Pest
<?php

test('basic request', function () {
    $response = $this->get('/');

    $response->assertStatus(200);
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * 基本のテスト例
     */
    public function test_a_basic_request(): void
    {
        $response = $this->get('/');

        $response->assertStatus(200);
    }
}
```

通常、各テストはアプリケーションに対して 1 つのリクエストしか行わないようにしてください。１つのテストメソッドの中で複数のリクエストを実行すると、 予期せぬ動作が起きる可能性があります。

> [!NOTE]
> 利便性を良くするため、テストの実行時にCSRFミドルウェアを自動で無効にします。

<a name="customizing-request-headers"></a>
### リクエストヘッダのカスタマイズ

`withHeaders`メソッドを使用して、アプリケーションに送信する前にリクエストのヘッダをカスタマイズできます。このメソッドを使用すると、リクエストに必要なカスタムヘッダを追加できます。

```php tab=Pest
<?php

test('interacting with headers', function () {
    $response = $this->withHeaders([
        'X-Header' => 'Value',
    ])->post('/user', ['name' => 'Sally']);

    $response->assertStatus(201);
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * 基本的な機能テストの例
     */
    public function test_interacting_with_headers(): void
    {
        $response = $this->withHeaders([
            'X-Header' => 'Value',
        ])->post('/user', ['name' => 'Sally']);

        $response->assertStatus(201);
    }
}
```

<a name="cookies"></a>
### クッキー

リクエストを行う前に、`withCookie`または`withCookies`メソッドを使用してクッキー値を設定できます。`withCookie`メソッドは２つの引数としてCookieの名前と値を引数に取りますが、`withCookies`メソッドは名前／値ペアの配列を引数に取ります。

```php tab=Pest
<?php

test('interacting with cookies', function () {
    $response = $this->withCookie('color', 'blue')->get('/');

    $response = $this->withCookies([
        'color' => 'blue',
        'name' => 'Taylor',
    ])->get('/');

    //
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    public function test_interacting_with_cookies(): void
    {
        $response = $this->withCookie('color', 'blue')->get('/');

        $response = $this->withCookies([
            'color' => 'blue',
            'name' => 'Taylor',
        ])->get('/');

        //
    }
}
```

<a name="session-and-authentication"></a>
### セッション／認証

Laravelは、HTTPテスト中にセッションを操作するために、ヘルパをいくつか提供しています。まず、`withSession`メソッドへ配列を渡し、セッションデータを設定できます。これは、アプリケーションにリクエストを発行する前に、セッションにデータをロードする場合に役立ちます。

```php tab=Pest
<?php

test('interacting with the session', function () {
    $response = $this->withSession(['banned' => false])->get('/');

    //
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    public function test_interacting_with_the_session(): void
    {
        $response = $this->withSession(['banned' => false])->get('/');

        //
    }
}
```

Laravelのセッションは通常、現在認証しているユーザーの状態を維持するために使用します。したがって、`actingAs`ヘルパメソッドは、指定ユーザーを現在のユーザーとして認証する簡単な方法を提供します。たとえば、[モデルファクトリ](/docs/{{version}}/eloquent-factories)を使用して、ユーザーを生成および認証できます。

```php tab=Pest
<?php

use App\Models\User;

test('an action that requires authentication', function () {
    $user = User::factory()->create();

    $response = $this->actingAs($user)
        ->withSession(['banned' => false])
        ->get('/');

    //
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use App\Models\User;
use Tests\TestCase;

class ExampleTest extends TestCase
{
    public function test_an_action_that_requires_authentication(): void
    {
        $user = User::factory()->create();

        $response = $this->actingAs($user)
            ->withSession(['banned' => false])
            ->get('/');

        //
    }
}
```

`actingAs`メソッドの２番目の引数としてガード名を渡すことにより、特定のユーザーを認証するために使用するガードを指定することもできます。`actingAs`メソッドに指定したガードは、テストの間、デフォルトのガードにもなります。

```php
$this->actingAs($user, 'web');
```

リクエストが認証されていないことを保証したい場合は、`actingAsGuest`メソッドを使用してください。

```php
$this->actingAsGuest();
```

<a name="debugging-responses"></a>
### レスポンスのデバッグ

アプリケーションにテストリクエストを送ったあとは、`dump`、`dumpHeaders`、`dumpSession`メソッドを使用して、レスポンスの内容を調べてデバッグできます。

```php tab=Pest
<?php

test('basic test', function () {
    $response = $this->get('/');

    $response->dump();
    $response->dumpHeaders();
    $response->dumpSession();
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * 基本のテスト例
     */
    public function test_basic_test(): void
    {
        $response = $this->get('/');

        $response->dump();
        $response->dumpHeaders();
        $response->dumpSession();
    }
}
```

あるいは、`dd`、`ddHeaders`、`ddBody`、`ddJson`、`ddSession`メソッドを使って、レスポンスに関する情報をダンプしてから、実行を停止することもできます。

```php tab=Pest
<?php

test('basic test', function () {
    $response = $this->get('/');

    $response->dd();
    $response->ddHeaders();
    $response->ddBody();
    $response->ddJson();
    $response->ddSession();
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * 基本のテスト例
     */
    public function test_basic_test(): void
    {
        $response = $this->get('/');

        $response->dd();
        $response->ddHeaders();
        $response->ddBody();
        $response->ddJson();
        $response->ddSession();
    }
}
```

<a name="exception-handling"></a>
### 例外処理

ときには、アプリケーションが特定の例外を投げているかをテストしたい場合も起きます。これを行うために、`Exceptions`ファサードで例外ハンドラを「Fake」できます。例外ハンドラをFakeしたら、`assertReported`メソッドと`assertNotReported`メソッドを使用して、 リクエスト処理中に投げられる例外に対するアサートを行います。

```php tab=Pest
<?php

use App\Exceptions\InvalidOrderException;
use Illuminate\Support\Facades\Exceptions;

test('exception is thrown', function () {
    Exceptions::fake();

    $response = $this->get('/order/1');

    // ある例外が投げられることをアサート
    Exceptions::assertReported(InvalidOrderException::class);

    // 例外に対してアサート
    Exceptions::assertReported(function (InvalidOrderException $e) {
        return $e->getMessage() === 'The order was invalid.';
    });
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use App\Exceptions\InvalidOrderException;
use Illuminate\Support\Facades\Exceptions;
use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * 基本のテスト例
     */
    public function test_exception_is_thrown(): void
    {
        Exceptions::fake();

        $response = $this->get('/');

        // ある例外が投げられることをアサート
        Exceptions::assertReported(InvalidOrderException::class);

        // 例外に対してアサート
        Exceptions::assertReported(function (InvalidOrderException $e) {
            return $e->getMessage() === 'The order was invalid.';
        });
    }
}
```

`assertNotReported`メソッドと`assertNothingReported`メソッドを使うと、リクエスト処理中に指定例外が投げられなかった、もしくは例外が全く投げられなかったことを宣言できます。

```php
Exceptions::assertNotReported(InvalidOrderException::class);

Exceptions::assertNothingReported();
```

リクエストを行う前に`withoutExceptionHandling`メソッドを呼び出せば、指定リクエストの例外処理を完全に無効にできます。

```php
$response = $this->withoutExceptionHandling()->get('/');
```

加えて、PHP 言語やアプリケーションが使用しているライブラリで廃止された機能をアプリケーションが使用していないことを確認したい場合は、リクエストを行う前に`withoutDeprecationHandling`メソッドを呼び出してください。この廃止例外の処理を無効にすると、deprecationの警告が例外に変換され、テストが失敗するようになります。

```php
$response = $this->withoutDeprecationHandling()->get('/');
```

`assertThrows`メソッドを使用すると、指定クロージャ内のコードが、特定の型の例外を投げることを宣言できます。

```php
$this->assertThrows(
    fn () => (new ProcessOrder)->execute(),
    OrderInvalid::class
);
```

投げられた例外を検査し、アサートしたい場合は、`assertThrows`メソッドの第２引数へクロージャを指定します。

```php
$this->assertThrows(
    fn () => (new ProcessOrder)->execute(),
    fn (OrderInvalid $e) => $e->orderId() === 123
);
```

`assertDoesntThrow`メソッドは、指定クロージャ内のコードが例外を投げないことを宣言するために使用します。

```php
$this->assertDoesntThrow(fn () => (new ProcessOrder)->execute());
```

<a name="testing-json-apis"></a>
## JSON APIのテスト

Laravelは、JSON APIとそのレスポンスをテストするためのヘルパもいくつか提供しています。たとえば、`json`、`getJson`、`postJson`、`putJson`、`patchJson`、`deleteJson`、`optionsJson`メソッドを使用して、さまざまなHTTP動詞でJSONリクエストを発行できます。これらのメソッドにデータとヘッダを簡単に渡すこともできます。まず、`/api/user`に対して`POST`リクエストを作成し、期待されるJSONデータが返されたことを宣言するテストを作成しましょう。

```php tab=Pest
<?php

test('making an api request', function () {
    $response = $this->postJson('/api/user', ['name' => 'Sally']);

    $response
        ->assertStatus(201)
        ->assertJson([
            'created' => true,
        ]);
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * 基本的な機能テストの例
     */
    public function test_making_an_api_request(): void
    {
        $response = $this->postJson('/api/user', ['name' => 'Sally']);

        $response
            ->assertStatus(201)
            ->assertJson([
                'created' => true,
            ]);
    }
}
```

さらに、JSONレスポンスデータは、レスポンス上の配列変数としてアクセスできるため、JSONレスポンス内で返された個々の値を調べるのに便利です。

```php tab=Pest
expect($response['created'])->toBeTrue();
```

```php tab=PHPUnit
$this->assertTrue($response['created']);
```

> [!NOTE]
> `assertJson`メソッドはレスポンスを配列に変換し、指定配列がアプリケーションが返すJSONレスポンス内に存在することを確認します。したがって、JSONレスポンスに他のプロパティがある場合でも、指定するフラグメントが存在する限り、このテストは合格します。

<a name="verifying-exact-match"></a>
#### 厳密なJSON一致のアサート

前述のように、`assertJson`メソッドを使用して、JSONのフラグメントがJSONレスポンス内に存在することをアサートできます。指定した配列とアプリケーションが返してきたJSONが**完全に一致**することを確認したい場合は、`assertExactJson`メソッドを使用する必要があります。

```php tab=Pest
<?php

test('asserting an exact json match', function () {
    $response = $this->postJson('/user', ['name' => 'Sally']);

    $response
        ->assertStatus(201)
        ->assertExactJson([
            'created' => true,
        ]);
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * 基本的な機能テストの例
     */
    public function test_asserting_an_exact_json_match(): void
    {
        $response = $this->postJson('/user', ['name' => 'Sally']);

        $response
            ->assertStatus(201)
            ->assertExactJson([
                'created' => true,
            ]);
    }
}
```

<a name="verifying-json-paths"></a>
#### JSONパスでのアサート

JSONレスポンスの指定パスに指定データが含まれていることを確認する場合は、`assertJsonPath`メソッドを使用する必要があります。

```php tab=Pest
<?php

test('asserting a json path value', function () {
    $response = $this->postJson('/user', ['name' => 'Sally']);

    $response
        ->assertStatus(201)
        ->assertJsonPath('team.owner.name', 'Darian');
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * 基本的な機能テストの例
     */
    public function test_asserting_a_json_paths_value(): void
    {
        $response = $this->postJson('/user', ['name' => 'Sally']);

        $response
            ->assertStatus(201)
            ->assertJsonPath('team.owner.name', 'Darian');
    }
}
```

`assertJsonPath`メソッドはクロージャも引数に取れます。クロージャはアサートをパスするか動的に判断するため使用されます。

```php
$response->assertJsonPath('team.owner.name', fn (string $name) => strlen($name) >= 3);
```

複数のJSONパスを一度にアサートする必要がある場合は、`assertJsonPaths`メソッドを使用します。各パスの期待値にはクロージャも指定できます。

```php
$response->assertJsonPaths([
    'team.owner.name' => 'Darian',
    'team.owner.email' => fn (string $email) => str($email)->is('*@laravel.com'),
    'team.members.0.name' => 'Sally',
]);
```

`assertJsonMissingPaths`メソッドを使用して、レスポンスに複数のJSONパスが含まれていないことをアサートできます。

```php
$response->assertJsonMissingPaths([
    'team.owner.password',
    'team.members.0.api_token',
]);
```

<a name="fluent-json-testing"></a>
### FluentなJSONテスト

また、LaravelはアプリケーションのJSONレスポンスをスムーズにテストする美しい方法を提供しています。まず始めに、`assertJson`メソッドにクロージャを渡します。このクロージャは、アプリケーションが返すJSONに対してアサートを行うために使用できる、`Illuminate\Testing\Fluent\AssertableJson`のインスタンスで呼び出されます。`where`メソッドはJSONの特定の属性に対してアサートを行うために使用でき、`missing`メソッドはJSONに特定の属性がないことをアサートするために使用できます。

```php tab=Pest
use Illuminate\Testing\Fluent\AssertableJson;

test('fluent json', function () {
    $response = $this->getJson('/users/1');

    $response
        ->assertJson(fn (AssertableJson $json) =>
            $json->where('id', 1)
                ->where('name', 'Victoria Faith')
                ->where('email', fn (string $email) => str($email)->is('victoria@gmail.com'))
                ->whereNot('status', 'pending')
                ->missing('password')
                ->etc()
        );
});
```

```php tab=PHPUnit
use Illuminate\Testing\Fluent\AssertableJson;

/**
 * 基本的な機能テスト例
 */
public function test_fluent_json(): void
{
    $response = $this->getJson('/users/1');

    $response
        ->assertJson(fn (AssertableJson $json) =>
            $json->where('id', 1)
                ->where('name', 'Victoria Faith')
                ->where('email', fn (string $email) => str($email)->is('victoria@gmail.com'))
                ->whereNot('status', 'pending')
                ->missing('password')
                ->etc()
        );
}
```

#### `etc`メソッドを理解する

上記の例では、アサートのチェーンの最後で`etc`メソッドを呼び出したことに気づかれた方もいらっしゃるでしょう。このメソッドはLaravelへJSONオブジェクト中に他の属性が存在する可能性があることを伝えます。`etc`メソッドが使用されていない場合は、JSONオブジェクトに他の属性が存在していることをアサートしていないため、テストは失敗します。

この動作の意図は、属性に対して明示的にアサートを行うか、`etc` メソッドで追加の属性を明示的に許可することで、JSONレスポンスで意図せず機密情報を公開してしまうことを防ぐことにあります。

しかし、`etc`メソッドをアサートのチェーンに含めないからといっても、JSONオブジェクトのネストに含まれる配列へ、追加の属性が追加されないわけではないことを認識しておく必要はあります。`etc`メソッドは、`etc`メソッドを呼び出したネストレベルで、追加の属性が存在しないことを保証するだけです。

<a name="asserting-json-attribute-presence-and-absence"></a>
#### 属性の有無をアサートする

属性が存在しているかどうかをアサートするには、`has`と`missing`メソッドを使います。

```php
$response->assertJson(fn (AssertableJson $json) =>
    $json->has('data')
        ->missing('message')
);
```

さらに、`hasAll`と`missingAll`メソッドは、複数の属性の有無を同時にアサートできます。

```php
$response->assertJson(fn (AssertableJson $json) =>
    $json->hasAll(['status', 'data'])
        ->missingAll(['message', 'code'])
);
```

`hasAny`メソッドを使用して、指定する属性リスト中に少なくとも１つ存在しているか判断できます。

```php
$response->assertJson(fn (AssertableJson $json) =>
    $json->has('status')
        ->hasAny('data', 'message', 'code')
);
```

<a name="asserting-against-json-collections"></a>
#### JSONコレクションに対するアサート

多くの場合、ルートは複数のユーザーなど、複数の項目を含むJSONレスポンスを返します。

```php
Route::get('/users', function () {
    return User::all();
});
```

このような状況では、レスポンスに含まれているユーザーに対するアサートを行うために、fluentなJSONオブジェクトの`has`メソッドを使用することができます。例として、JSONレスポンスに３つのユーザーが含まれていることをアサートしましょう。次に、`first`メソッドを使用して、コレクション内の最初のユーザーに関するいくつかのアサートを行います。`first`メソッドは、JSONコレクション内の最初のオブジェクトに関するアサートを行うために使用できる別のアサートJSON文字列を受信するクロージャを引数に取ります。

```php
$response
    ->assertJson(fn (AssertableJson $json) =>
        $json->has(3)
            ->first(fn (AssertableJson $json) =>
                $json->where('id', 1)
                    ->where('name', 'Victoria Faith')
                    ->where('email', fn (string $email) => str($email)->is('victoria@gmail.com'))
                    ->missing('password')
                    ->etc()
            )
    );
```

JSONコレクションのすべてのアイテムに対して同じアサートを行いたい場合は、`each`メソッドを使用できます。

```php
$response
  ->assertJson(fn (AssertableJson $json) =>
      $json->has(3)
          ->each(fn (AssertableJson $json) =>
              $json->whereType('id', 'integer')
                  ->whereType('name', 'string')
                  ->whereType('email', 'string')
                  ->missing('password')
                  ->etc()
          )
  );
```

<a name="scoping-json-collection-assertions"></a>
#### JSONコレクションをスコープするアサーション

時々、アプリケーションのルートは名前付きキーが割り当てられているJSONコレクションを返します。

```php
Route::get('/users', function () {
    return [
        'meta' => [...],
        'users' => User::all(),
    ];
});
```

これらのルートをテストするときは、コレクション内の項目数に対して`has`メソッドを使えます。さらに、`has`メソッドを使用してアサーションチェーンをスコープできます。

```php
$response
    ->assertJson(fn (AssertableJson $json) =>
        $json->has('meta')
            ->has('users', 3)
            ->has('users.0', fn (AssertableJson $json) =>
                $json->where('id', 1)
                    ->where('name', 'Victoria Faith')
                    ->where('email', fn (string $email) => str($email)->is('victoria@gmail.com'))
                    ->missing('password')
                    ->etc()
            )
    );
```

ただし、`has`コレクションに`has`コレクションにアサートする２つの別々の呼び出しをするのではなく、クロージャを３番目の引数に渡す呼び出し一つにまとめられます。これで、クロージャが自動的に呼び出され、コレクション内の最初の項目にスコープされます。

```php
$response
    ->assertJson(fn (AssertableJson $json) =>
        $json->has('meta')
            ->has('users', 3, fn (AssertableJson $json) =>
                $json->where('id', 1)
                    ->where('name', 'Victoria Faith')
                    ->where('email', fn (string $email) => str($email)->is('victoria@gmail.com'))
                    ->missing('password')
                    ->etc()
            )
    );
```

<a name="asserting-json-types"></a>
#### JSONタイプのアサート

JSONレスポンス内のプロパティが特定の型のものであることをアサートできます。`Illuminate\Testing\Fluent\AssertableJson`クラスは、これを行う`whereType`と`whereAllType`メソッドを提供しています。

```php
$response->assertJson(fn (AssertableJson $json) =>
    $json->whereType('id', 'integer')
        ->whereAllType([
            'users.0.name' => 'string',
            'meta' => 'array'
        ])
);
```

複数のタイプを指定するには `|` 文字を使用するか、タイプの配列を `whereType` メソッドの 2 番目のパラメータとして渡します。レスポンスの値がリストアップされたタイプのいずれかであれば、アサーションは成功します。

```php
$response->assertJson(fn (AssertableJson $json) =>
    $json->whereType('name', 'string|null')
        ->whereType('id', ['string', 'integer'])
);
```

`whereType`と`whereAllType`メソッドは、`string`、`integer`、`double`、`boolean`、`array`、`null`タイプを認識します。

<a name="testing-file-uploads"></a>
## ファイルアップロードのテスト

`Illuminate\Http\UploadedFile`クラスは、テスト用のダミーファイルまたは画像を生成するために使用できる`fake`メソッドを提供しています。これを`Storage`ファサードの`fake`メソッドと組み合わせると、ファイルアップロードのテストが大幅に簡素化されます。たとえば、次の２つの機能を組み合わせて、アバターのアップロードフォームを簡単にテストできます。

```php tab=Pest
<?php

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

test('avatars can be uploaded', function () {
    Storage::fake('avatars');

    $file = UploadedFile::fake()->image('avatar.jpg');

    $response = $this->post('/avatar', [
        'avatar' => $file,
    ]);

    Storage::disk('avatars')->assertExists($file->hashName());
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ExampleTest extends TestCase
{
    public function test_avatars_can_be_uploaded(): void
    {
        Storage::fake('avatars');

        $file = UploadedFile::fake()->image('avatar.jpg');

        $response = $this->post('/avatar', [
            'avatar' => $file,
        ]);

        Storage::disk('avatars')->assertExists($file->hashName());
    }
}
```

指定ファイルが存在しないことを宣言したい場合は、`Storage`ファサードが提供する`assertMissing`メソッドを使用できます。

```php
Storage::fake('avatars');

// ...

Storage::disk('avatars')->assertMissing('missing.jpg');
```

<a name="fake-file-customization"></a>
#### fakeファイルのカスタマイズ

`UploadedFile`クラスが提供する`fake`メソッドを使用してファイルを作成する場合、アプリケーションのバリデーションルールをより適切にテストするために、画像の幅、高さ、およびサイズ(キロバイト単位)を指定できます。

```php
UploadedFile::fake()->image('avatar.jpg', $width, $height)->size(100);
```

画像に加えて、`create`メソッドを使用して他のタイプのファイルも作成できます。

```php
UploadedFile::fake()->create('document.pdf', $sizeInKilobytes);
```

必要に応じて、メソッドに`$mimeType`引数を渡し、ファイルが返すMIMEタイプを明示的に定義できます。

```php
UploadedFile::fake()->create(
    'document.pdf', $sizeInKilobytes, 'application/pdf'
);
```

<a name="testing-views"></a>
## ビューのテスト

Laravelを使用すると、アプリケーションに対してシミュレートするHTTPリクエストを作成せずにビューをレンダすることもできます。それには、テスト内で`view`メソッドを呼び出してください。`view`メソッドは、ビュー名とオプションのデータ配列を引数に取ります。このメソッドは`Illuminate\Testing\TestView`のインスタンスを返します。これは、ビューのコンテンツに関するアサートを簡単に作成するためのメソッドをいくつか提供しています。

```php tab=Pest
<?php

test('a welcome view can be rendered', function () {
    $view = $this->view('welcome', ['name' => 'Taylor']);

    $view->assertSee('Taylor');
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use Tests\TestCase;

class ExampleTest extends TestCase
{
    public function test_a_welcome_view_can_be_rendered(): void
    {
        $view = $this->view('welcome', ['name' => 'Taylor']);

        $view->assertSee('Taylor');
    }
}
```

`TestView`クラスには、次のアサーションメソッドを用意しています。`assertSee`、`assertSeeHtml`、`assertSeeHtmlInOrder`、`assertSeeInOrder`、`assertSeeText`、`assertSeeTextInOrder`、`assertDontSee`、`assertDontSeeHtml`、`assertDontSeeText`。

必要に応じて、`TestView`インスタンスを文字列にキャストすることで、レンダリングされた素のビューコンテンツを取得できます。

```php
$contents = (string) $this->view('welcome');
```

<a name="sharing-errors"></a>
#### エラーの共有

一部のビューは、[Laravelが提供するグローバルエラーバッグ](/docs/{{version}}/validation#quick-displaying-the-validation-errors)で共有されるエラーに依存する場合があります。エラーバッグをエラーメッセージでハイドレートするには、`withViewErrors`メソッドを使用できます。

```php
$view = $this->withViewErrors([
    'name' => ['Please provide a valid name.']
])->view('form');

$view->assertSee('Please provide a valid name.');
```

<a name="rendering-blade-and-components"></a>
### Bladeとコンポーネントのレンダ

必要に応じて、`blade`メソッドを使用して、素の[Blade](/docs/{{version}}/blade)文字列を評価およびレンダできます。`view`メソッドと同様に、`blade`メソッドは`Illuminate\Testing\TestView`のインスタンスを返します。

```php
$view = $this->blade(
    '<x-component :name="$name" />',
    ['name' => 'Taylor']
);

$view->assertSee('Taylor');
```

`component`メソッドを使用して、[ブレードコンポーネント](/docs/{{version}}/Blade#components)を評価およびレンダできます。`component`メソッドは`Illuminate\Testing\TestComponent`のインスタンスを返します。

```php
$view = $this->component(Profile::class, ['name' => 'Taylor']);

$view->assertSee('Taylor');
```

<a name="caching-routes"></a>
## ルートのキャッシュ

テストを実行する前に、Laravelはアプリケーションの新しいインスタンスを起動し、定義済みのルートをすべて収集します。アプリケーションに多くのルートファイルがある場合、テストケースに`Illuminate\Foundation\Testing\WithCachedRoutes`トレイトを追加することをお勧めします。このトレイトを使用するテストでは、ルートは一度構築後メモリに保存するため、ルート収集プロセスをテストスイート内のすべてのテストに対して一度だけ実行します。

```php tab=Pest
<?php

use App\Http\Controllers\UserController;
use Illuminate\Foundation\Testing\WithCachedRoutes;

pest()->use(WithCachedRoutes::class);

test('basic example', function () {
    $this->get(action([UserController::class, 'index']));

    // …
});
```

```php tab=PHPUnit
<?php

namespace Tests\Feature;

use App\Http\Controllers\UserController;
use Illuminate\Foundation\Testing\WithCachedRoutes;
use Tests\TestCase;

class BasicTest extends TestCase
{
    use WithCachedRoutes;

    /**
     * 基本的な機能テストの例
     */
    public function test_basic_example(): void
    {
        $response = $this->get(action([UserController::class, 'index']));

        // …
    }
}
```

<a name="available-assertions"></a>
## 利用可能なアサート

<a name="response-assertions"></a>
### レスポンスのアサート

Laravelの`Illuminate\Testing\TestResponse`クラスは、アプリケーションをテストするときに利用できるさまざまなカスタムアサートメソッドを提供します。これらのアサートは、`json`、`get`、`post`、`put`、`delete`テストメソッドが返すレスポンスからアクセスできます。

<style>
    .collection-method-list > p {
        columns: 14.4em 2; -moz-columns: 14.4em 2; -webkit-columns: 14.4em 2;
    }

    .collection-method-list a {
        display: block;
        overflow: hidden;
        text-overflow: ellipsis;
        white-space: nowrap;
    }
</style>

<div class="collection-method-list" markdown="1">

[assertAccepted](#assert-accepted)
[assertBadRequest](#assert-bad-request)
[assertClientError](#assert-client-error)
[assertConflict](#assert-conflict)
[assertCookie](#assert-cookie)
[assertCookieExpired](#assert-cookie-expired)
[assertCookieNotExpired](#assert-cookie-not-expired)
[assertCookieMissing](#assert-cookie-missing)
[assertCreated](#assert-created)
[assertDontSee](#assert-dont-see)
[assertDontSeeHtml](#assert-dont-see-html)
[assertDontSeeText](#assert-dont-see-text)
[assertDownload](#assert-download)
[assertExactJson](#assert-exact-json)
[assertExactJsonStructure](#assert-exact-json-structure)
[assertFailedDependency](#assert-failed-dependency)
[assertForbidden](#assert-forbidden)
[assertFound](#assert-found)
[assertGone](#assert-gone)
[assertHeader](#assert-header)
[assertHeaderContains](#assert-header-contains)
[assertHeaderMissing](#assert-header-missing)
[assertInternalServerError](#assert-internal-server-error)
[assertJson](#assert-json)
[assertJsonCount](#assert-json-count)
[assertJsonFragment](#assert-json-fragment)
[assertJsonIsArray](#assert-json-is-array)
[assertJsonIsObject](#assert-json-is-object)
[assertJsonMissing](#assert-json-missing)
[assertJsonMissingExact](#assert-json-missing-exact)
[assertJsonMissingValidationErrors](#assert-json-missing-validation-errors)
[assertJsonPath](#assert-json-path)
[assertJsonPaths](#assert-json-paths)
[assertJsonMissingPath](#assert-json-missing-path)
[assertJsonMissingPaths](#assert-json-missing-paths)
[assertJsonStructure](#assert-json-structure)
[assertJsonValidationErrors](#assert-json-validation-errors)
[assertJsonValidationErrorFor](#assert-json-validation-error-for)
[assertLocation](#assert-location)
[assertMethodNotAllowed](#assert-method-not-allowed)
[assertMovedPermanently](#assert-moved-permanently)
[assertContent](#assert-content)
[assertNoContent](#assert-no-content)
[assertStreamed](#assert-streamed)
[assertNotStreamed](#assert-not-streamed)
[assertStreamedContent](#assert-streamed-content)
[assertStreamedJsonContent](#assert-streamed-json-content)
[assertNotFound](#assert-not-found)
[assertOk](#assert-ok)
[assertPaymentRequired](#assert-payment-required)
[assertPlainCookie](#assert-plain-cookie)
[assertRedirect](#assert-redirect)
[assertRedirectBack](#assert-redirect-back)
[assertRedirectBackWithErrors](#assert-redirect-back-with-errors)
[assertRedirectBackWithoutErrors](#assert-redirect-back-without-errors)
[assertRedirectContains](#assert-redirect-contains)
[assertRedirectToAction](#assert-redirect-to-action)
[assertRedirectToRoute](#assert-redirect-to-route)
[assertRedirectToSignedRoute](#assert-redirect-to-signed-route)
[assertRequestTimeout](#assert-request-timeout)
[assertSee](#assert-see)
[assertSeeHtml](#assert-see-html)
[assertSeeHtmlInOrder](#assert-see-html-in-order)
[assertSeeInOrder](#assert-see-in-order)
[assertSeeText](#assert-see-text)
[assertSeeTextInOrder](#assert-see-text-in-order)
[assertServerError](#assert-server-error)
[assertServiceUnavailable](#assert-service-unavailable)
[assertSessionHas](#assert-session-has)
[assertSessionHasInput](#assert-session-has-input)
[assertSessionHasAll](#assert-session-has-all)
[assertSessionHasErrors](#assert-session-has-errors)
[assertSessionHasErrorsIn](#assert-session-has-errors-in)
[assertSessionHasNoErrors](#assert-session-has-no-errors)
[assertSessionDoesntHaveErrors](#assert-session-doesnt-have-errors)
[assertSessionMissing](#assert-session-missing)
[assertSessionMissingInput](#assert-session-missing-input)
[assertStatus](#assert-status)
[assertSuccessful](#assert-successful)
[assertTooManyRequests](#assert-too-many-requests)
[assertUnauthorized](#assert-unauthorized)
[assertUnprocessable](#assert-unprocessable)
[assertUnsupportedMediaType](#assert-unsupported-media-type)
[assertValid](#assert-valid)
[assertInvalid](#assert-invalid)
[assertViewHas](#assert-view-has)
[assertViewHasAll](#assert-view-has-all)
[assertViewIs](#assert-view-is)
[assertViewMissing](#assert-view-missing)

</div>

<a name="assert-accepted"></a>
#### assertAccepted

レスポンスのHTTPステータスコードが、Accepted（202）であることを宣言します。

```php
$response->assertAccepted();
```

<a name="assert-bad-request"></a>
#### assertBadRequest

レスポンスのHTTPステータスコードが、Bad Request（400）であることを宣言します。

```php
$response->assertBadRequest();
```

<a name="assert-client-error"></a>
#### assertClientError

レスポンスのHTTPステータスコードが、クライアントエラー（400以上、500未満）であることを宣言します。

```php
$response->assertClientError();
```

<a name="assert-conflict"></a>
#### assertConflict

レスポンスのHTTPステータスコードが、conflict（409）であることを宣言します。

```php
$response->assertConflict();
```

<a name="assert-cookie"></a>
#### assertCookie

レスポンスに指定するクッキーが含まれていることを宣言します。

```php
$response->assertCookie($cookieName, $value = null);
```

<a name="assert-cookie-expired"></a>
#### assertCookieExpired

レスポンスに指定するクッキーが含まれており、有効期限が切れていることを宣言します。

```php
$response->assertCookieExpired($cookieName);
```

<a name="assert-cookie-not-expired"></a>
#### assertCookieNotExpired

レスポンスに指定するクッキーが含まれており、有効期限が切れていないことを宣言します。

```php
$response->assertCookieNotExpired($cookieName);
```

<a name="assert-cookie-missing"></a>
#### assertCookieMissing

レスポンスに指定するクッキーが含まれていないことを宣言します。

```php
$response->assertCookieMissing($cookieName);
```

<a name="assert-created"></a>
#### assertCreated

レスポンスに201 HTTPステータスコードがあることを宣言します。

```php
$response->assertCreated();
```

<a name="assert-dont-see"></a>
#### assertDontSee

指定する文字列が、アプリケーションが返すレスポンスに含まれていないことを宣言します。このアサートは、２番目の引数に`false`を渡さない限り、指定する文字列を自動的にエスケープします。

```php
$response->assertDontSee($value, $escape = true);
```

<a name="assert-dont-see-html"></a>
#### assertDontSeeHtml

指定するHTML文字列が、アプリケーションのレスポンスに含まれていないことを宣言します。このアサートは、エスケープ引数を`false`に設定した`assertDontSee`のエイリアスです。

```php
$response->assertDontSeeHtml($value);
```

<a name="assert-dont-see-text"></a>
#### assertDontSeeText

指定する文字列がレスポンステキストに含まれていないことを宣言します。このアサートは、２番目の引数に`false`を渡さない限り、指定する文字列を自動的にエスケープします。このメソッドは、アサートを作成する前に、レスポンスコンテンツを`strip_tags` PHP関数へ渡します。

```php
$response->assertDontSeeText($value, $escape = true);
```

<a name="assert-download"></a>
#### assertDownload

レスポンスが「ダウンロード」であることを宣言します。通常、`Response::download`レスポンス、`BinaryFileResponse`、または`Storage::download`レスポンスを返すルートが起動されたことを意味します。

```php
$response->assertDownload();
```

お望みであれば、ダウンロード可能なファイルに指定のファイル名が付与されていることを宣言することもできます。

```php
$response->assertDownload('image.jpg');
```

<a name="assert-exact-json"></a>
#### assertExactJson

レスポンスが、完全一致する指定JSONデータを含んでいることを宣言します。

```php
$response->assertExactJson(array $data);
```

<a name="assert-exact-json-structure"></a>
#### assertExactJsonStructure

レスポンスが、指定JSON構造と完全に一致するものを含んでいることを宣言します。

```php
$response->assertExactJsonStructure(array $data);
```

このメソッドは、[assertJsonStructure](#assert-json-structure)をより厳密にしたものです。`assertJsonStructure`とは対照的に、このメソッドは、レスポンスが明示的に期待されていないJSON構造のキーを含む場合、失敗します。

<a name="assert-failed-dependency"></a>
#### assertFailedDependency

レスポンスがFailed Dependency(424) HTTPステータスコードであることをアサートします。

```php
$response->assertFailedDependency();
```

<a name="assert-forbidden"></a>
#### assertForbidden

レスポンスにForbidden（403）HTTPステータスコードがあることを宣言します。

```php
$response->assertForbidden();
```

<a name="assert-found"></a>
#### assertFound

レスポンスのHTTPステータスコードが、found（302）であることを宣言します。

```php
$response->assertFound();
```

<a name="assert-gone"></a>
#### assertGone

レスポンスのHTTPステータスコードが、gone（410）であることを宣言します。

```php
$response->assertGone();
```

<a name="assert-header"></a>
#### assertHeader

指定するヘッダと値がレスポンスに存在することを宣言します。

```php
$response->assertHeader($headerName, $value = null);
```

<a name="assert-header-contains"></a>
#### assertHeaderContains

指定したヘッダが、指定部分文字列値を含むことを宣言します。

```php
$response->assertHeaderContains($headerName, $value);
```

<a name="assert-header-missing"></a>
#### assertHeaderMissing

指定するヘッダがレスポンスに存在しないことを宣言します。

```php
$response->assertHeaderMissing($headerName);
```

<a name="assert-internal-server-error"></a>
#### assertInternalServerError

レスポンスのHTTPステータスコードが、Internal Server Error（500）であることを宣言します。

```php
$response->assertInternalServerError();
```

<a name="assert-json"></a>
#### assertJson

レスポンスに指定するJSONデータが含まれていることを宣言します。

```php
$response->assertJson(array $data, $strict = false);
```

`assertJson`メソッドはレスポンスを配列に変換し、指定する配列がアプリケーションが返すJSONレスポンス内に存在していることを確認します。したがって、JSONレスポンスに他のプロパティがある場合でも、指定するフラグメントが存在する限り、このテストは合格します。

<a name="assert-json-count"></a>
#### assertJsonCount

レスポンスJSONに、指定するキーに予想されるアイテム数の配列があることを宣言します。

```php
$response->assertJsonCount($count, $key = null);
```

<a name="assert-json-fragment"></a>
#### assertJsonFragment

レスポンス中のどこかに指定JSONデータが含まれていることを宣言します。

```php
Route::get('/users', function () {
    return [
        'users' => [
            [
                'name' => 'Taylor Otwell',
            ],
        ],
    ];
});

$response->assertJsonFragment(['name' => 'Taylor Otwell']);
```

<a name="assert-json-is-array"></a>
#### assertJsonIsArray

レスポンスのJSONが、配列であることを宣言します。

```php
$response->assertJsonIsArray();
```

<a name="assert-json-is-object"></a>
#### assertJsonIsObject

レスポンスのJSONが、オブジェクトであることを宣言します。

```php
$response->assertJsonIsObject();
```

<a name="assert-json-missing"></a>
#### assertJsonMissing

レスポンスに指定するJSONデータが含まれていないことを宣言します。

```php
$response->assertJsonMissing(array $data);
```

<a name="assert-json-missing-exact"></a>
#### assertJsonMissingExact

レスポンスに完全一致するJSONデータが含まれていないことを宣言します。

```php
$response->assertJsonMissingExact(array $data);
```

<a name="assert-json-missing-validation-errors"></a>
#### assertJsonMissingValidationErrors

指定するキーのJSONバリデーションエラーがレスポンスにないことを宣言します。

```php
$response->assertJsonMissingValidationErrors($keys);
```

> [!NOTE]
> より一般的な[assertValid](#assert-valid)メソッドを使用して、JSONで返されたレスポンスにバリデーションエラーがなく、**かつ**セッションストレージにエラーが一時保存されていないことを宣言できます。

<a name="assert-json-path"></a>
#### assertJsonPath

レスポンスに、指定するパスの指定するデータが含まれていることを宣言します。

```php
$response->assertJsonPath($path, $expectedValue);
```

たとえば、アプリケーションが以下のJSONレスポンスを返す場合：

```json
{
    "user": {
        "name": "Steve Schoger"
    }
}
```

`user`オブジェクトの`name`プロパティが次のように指定する値に一致すると宣言することができます。

```php
$response->assertJsonPath('user.name', 'Steve Schoger');
```

<a name="assert-json-paths"></a>
#### assertJsonPaths

レスポンスの指定したパスに、指定したデータが含まれていることを宣言します。

```php
$response->assertJsonPaths(array $paths);
```

たとえば、レスポンス内の複数の値を一度に宣言できます。

```php
$response->assertJsonPaths([
    'user.name' => 'Steve Schoger',
    'user.email' => fn (string $email) => str($email)->endsWith('@laravel.com'),
]);
```

<a name="assert-json-missing-path"></a>
#### assertJsonMissingPath

レスポンスに、指定するパスが含まれないことを宣言します。

```php
$response->assertJsonMissingPath($path);
```

たとえば、アプリケーションが以下のJSONレスポンスを返す場合：

```json
{
    "user": {
        "name": "Steve Schoger"
    }
}
```

`user`オブジェクトに`email`プロパティが含まれていないことを宣言できるでしょう。

```php
$response->assertJsonMissingPath('user.email');
```

<a name="assert-json-missing-paths"></a>
#### assertJsonMissingPaths

レスポンスに指定したパスが含まれていないことを宣言します。

```php
$response->assertJsonMissingPaths($paths);
```

たとえば、レスポンスから複数のパスが見つからないことを宣言できます。

```php
$response->assertJsonMissingPaths([
    'user.email',
    'user.password',
]);
```

<a name="assert-json-structure"></a>
#### assertJsonStructure

レスポンスが指定のJSON構造を持っていることを宣言します。

```php
$response->assertJsonStructure(array $structure);
```

たとえば、アプリケーションが返すJSONレスポンスに次のデータが含まれている場合:

```json
{
    "user": {
        "name": "Steve Schoger"
    }
}
```

次のように、JSON構造がエクスペクテーションに一致すると宣言できます。

```php
$response->assertJsonStructure([
    'user' => [
        'name',
    ]
]);
```

時々、アプリケーションが返すJSONレスポンスには、オブジェクトの配列が含まれている可能性があります。

```json
{
    "user": [
        {
            "name": "Steve Schoger",
            "age": 55,
            "location": "Earth"
        },
        {
            "name": "Mary Schoger",
            "age": 60,
            "location": "Earth"
        }
    ]
}
```

この状況では、`*`文字を使って配列内のすべてのオブジェクトの構造に対して宣言できます。

```php
$response->assertJsonStructure([
    'user' => [
        '*' => [
             'name',
             'age',
             'location'
        ]
    ]
]);
```

<a name="assert-json-validation-errors"></a>
#### assertJsonValidationErrors

レスポンスへ、指定するキーに対する指定するJSONバリデーションエラーがあることを宣言します。このメソッドは、バリデーションエラーがセッションに一時保存されているのではなく、バリデーションエラーをJSON構造として返すレスポンスに対して宣言する場合に使用する必要があります。

```php
$response->assertJsonValidationErrors(array $data, $responseKey = 'errors');
```

> [!NOTE]
> より一般的な[assertInvalid](#assert-invalid)メソッドを使用して、JSONで返されたレスポンスにバリデーションエラーが存在した、**もしくは**エラーがセッションストレージに一時保存されたことを宣言できます。

<a name="assert-json-validation-error-for"></a>
#### assertJsonValidationErrorFor

レスポンスが指定キーに対するJSONバリデーションエラーを持っていることを宣言します。

```php
$response->assertJsonValidationErrorFor(string $key, $responseKey = 'errors');
```

<a name="assert-method-not-allowed"></a>
#### assertMethodNotAllowed

レスポンスのHTTPステータスコードが、method not allowed（405）であることを宣言します。

```php
$response->assertMethodNotAllowed();
```

<a name="assert-moved-permanently"></a>
#### assertMovedPermanently

レスポンスのHTTPステータスコードが、moved permanently（301）であることを宣言します。

```php
$response->assertMovedPermanently();
```

<a name="assert-location"></a>
#### assertLocation

レスポンスの`Location`ヘッダに指定するURI値があることを宣言します。

```php
$response->assertLocation($uri);
```

<a name="assert-content"></a>
#### assertContent

指定した文字列が、レスポンスの内容と一致することを宣言します。

```php
$response->assertContent($value);
```

<a name="assert-no-content"></a>
#### assertNoContent

レスポンスに指定するHTTPステータスコードがあり、コンテンツがないことを宣言します。

```php
$response->assertNoContent($status = 204);
```

<a name="assert-streamed"></a>
#### assertStreamed

レスポンスがストリームレスポンスであることを宣言します。

```php
$response->assertStreamed();
```

<a name="assert-not-streamed"></a>
#### assertNotStreamed

レスポンスがストリームレスポンスでないことを宣言します。

```php
$response->assertNotStreamed();
```

<a name="assert-streamed-content"></a>
#### assertStreamedContent

指定文字列がストリームしたレスポンスの内容に一致することを宣言します。

```php
$response->assertStreamedContent($value);
```

<a name="assert-streamed-json-content"></a>
#### assertStreamedJsonContent

指定したデータがストリームしたJSONレスポンスの内容に一致することを宣言します。

```php
$response->assertStreamedJsonContent($value);
```

<a name="assert-not-found"></a>
#### assertNotFound

レスポンスにNot Found（404）HTTPステータスコードがあることを宣言します。

```php
$response->assertNotFound();
```

<a name="assert-ok"></a>
#### assertOk

レスポンスに200 HTTPステータスコードがあることを宣言します。

```php
$response->assertOk();
```

<a name="assert-payment-required"></a>
#### assertPaymentRequired

レスポンスのHTTPステータスコードが、payment required（402）であることを宣言します。

```php
$response->assertPaymentRequired();
```

<a name="assert-plain-cookie"></a>
#### assertPlainCookie

レスポンスに指定する暗号化されていないクッキーが含まれていることを宣言します。

```php
$response->assertPlainCookie($cookieName, $value = null);
```

<a name="assert-redirect"></a>
#### assertRedirect

レスポンスが指定するURIへのリダイレクトであることを宣言します。

```php
$response->assertRedirect($uri = null);
```

<a name="assert-redirect-back"></a>
#### assertRedirectBack

レスポンスが直前のページへリダイレクトで戻ることを宣言します。

```php
$response->assertRedirectBack();
```

<a name="assert-redirect-back-with-errors"></a>
#### assertRedirectBackWithErrors

レスポンスが直前のページへリダイレクトされ、[セッションに指定のエラーがあること](#assert-session-has-errors)を宣言します。

```php
$response->assertRedirectBackWithErrors(
    array $keys = [], $format = null, $errorBag = 'default'
);
```

<a name="assert-redirect-back-without-errors"></a>
#### assertRedirectBackWithoutErrors

レスポンスが直前のページへリダイレクトされ、セッションにエラーメッセージが含まれないことを宣言します。

```php
$response->assertRedirectBackWithoutErrors();
```

<a name="assert-redirect-contains"></a>
#### assertRedirectContains

レスポンスが指定文字列を含むURIへリダイレクトされることを宣言します。

```php
$response->assertRedirectContains($string);
```

<a name="assert-redirect-to-action"></a>
#### assertRedirectToAction

レスポンスが指定した[コントローラアクション](/docs/{{version}}/controllers)へのリダイレクトであることを宣言します。

```php
$response->assertRedirectToAction($name, parameters: []);
```

<a name="assert-redirect-to-route"></a>
#### assertRedirectToRoute

レスポンスが指定[名前付きルート](/docs/{{version}}/routing#named-routes)へリダイレクトすることを宣言します。

```php
$response->assertRedirectToRoute($name, $parameters = []);
```

<a name="assert-redirect-to-signed-route"></a>
#### assertRedirectToSignedRoute

レスポンスが指定[署名付きルート](/docs/{{version}}/urls#signed-urls)へリダイレクトすることを宣言します。

```php
$response->assertRedirectToSignedRoute($name = null, $parameters = []);
```

<a name="assert-request-timeout"></a>
#### assertRequestTimeout

レスポンスのHTTPステータスコードが、request timeout（408）であることを宣言します。

```php
$response->assertRequestTimeout();
```

<a name="assert-see"></a>
#### assertSee

指定する文字列がレスポンスに含まれていることを宣言します。このアサートは、２番目の引数に`false`を渡さない限り、指定する文字列を自動的にエスケープします。

```php
$response->assertSee($value, $escape = true);
```

<a name="assert-see-html"></a>
#### assertSeeHtml

指定したHTML文字列またはHTML文字列の配列が、レスポンスに含まれていることを宣言します。このアサートは、エスケープ引数を`false`に設定した`assertSee`のエイリアスです。

```php
$response->assertSeeHtml($value);
```

<a name="assert-see-html-in-order"></a>
#### assertSeeHtmlInOrder

指定したHTML文字列が、レスポンス内に指定した順序で含まれていることを宣言します。このアサートは、エスケープ引数を`false`に設定した`assertSeeInOrder`のエイリアスです。

```php
$response->assertSeeHtmlInOrder(array $values);
```

<a name="assert-see-in-order"></a>
#### assertSeeInOrder

指定する文字列がレスポンス内に順番に含まれていることを宣言します。このアサートは、2番目の引数へ`false`を渡さない限り、指定する文字列を自動的にエスケープします。

```php
$response->assertSeeInOrder(array $values, $escape = true);
```

<a name="assert-see-text"></a>
#### assertSeeText

指定する文字列がレスポンステキストに含まれていることを宣言します。このアサートは、2番目の引数に`false`を渡さない限り、指定する文字列を自動的にエスケープします。アサートが作成される前に、レスポンスの内容が`strip_tags`PHP関数に渡されます。

```php
$response->assertSeeText($value, $escape = true);
```

<a name="assert-see-text-in-order"></a>
#### assertSeeTextInOrder

指定する文字列がレスポンステキスト内に順番に含まれていることを宣言します。このアサートは、２番目の引数に`false`を渡さない限り、指定する文字列を自動的にエスケープします。アサートが作成される前に、レスポンスの内容が`strip_tags`PHP関数に渡されます。

```php
$response->assertSeeTextInOrder(array $values, $escape = true);
```

<a name="assert-server-error"></a>
#### assertServerError

レスポンスのHTTPステータスコードが、サーバエラー（500以上、600より小さい）であることを宣言します。

```php
$response->assertServerError();
```

<a name="assert-service-unavailable"></a>
#### assertServiceUnavailable

レスポンスのHTTPステータスコードが、Service Unavailable（503）であることを宣言します。

```php
$response->assertServiceUnavailable();
```

<a name="assert-session-has"></a>
#### assertSessionHas

セッションに指定するデータが含まれていることを宣言します。

```php
$response->assertSessionHas($key, $value = null);
```

必要であれば、クロージャを`assertSessionHas`メソッドの第２引数へ指定できます。クロージャが`true`を返せば、アサートは成功します。

```php
$response->assertSessionHas($key, function (User $value) {
    return $value->name === 'Taylor Otwell';
});
```

<a name="assert-session-has-input"></a>
#### assertSessionHasInput

セッションの[一時保存されている入力配列](/docs/{{version}}/response#redirecting-with-flashed-session-data)に指定する値があることを宣言します。

```php
$response->assertSessionHasInput($key, $value = null);
```

必要であれば、クロージャを`assertSessionHasInput`メソッドの第２引数へ指定できます。クロージャが`true`を返せば、アサートは成功します。

```php
use Illuminate\Support\Facades\Crypt;

$response->assertSessionHasInput($key, function (string $value) {
    return Crypt::decryptString($value) === 'secret';
});
```

<a name="assert-session-has-all"></a>
#### assertSessionHasAll

セッションにキー／値ペアの指定配列が含まれていることを宣言します。

```php
$response->assertSessionHasAll(array $data);
```

たとえば、アプリケーションのセッションに`name`キーと`status`キーが含まれている場合、両方が存在し、以下のような指定値を持っていると宣言できます。

```php
$response->assertSessionHasAll([
    'name' => 'Taylor Otwell',
    'status' => 'active',
]);
```

<a name="assert-session-has-errors"></a>
#### assertSessionHasErrors

指定する`$keys`のエラーがセッションに含まれていることを宣言します。`$keys`が連想配列の場合、セッションに各フィールド(キー)の特定のエラーメッセージ(値)が含まれていることを宣言します。このメソッドは、バリデーションエラーをJSON構造として返すのではなく、セッションに一時保存するルートをテストするときに使用する必要があります。

```php
$response->assertSessionHasErrors(
    array $keys = [], $format = null, $errorBag = 'default'
);
```

たとえば、`name`フィールドと`email`フィールドにセッションへ一時保存された検証エラーメッセージがあることを宣言するには、以下のように`assertSessionHasErrors`メソッドを呼び出すことができます。

```php
$response->assertSessionHasErrors(['name', 'email']);
```

または、特定のフィールドに特定のバリデーションエラーメッセージがあると宣言することもできます。

```php
$response->assertSessionHasErrors([
    'name' => 'The given name was invalid.'
]);
```

> [!NOTE]
> より一般的な[assertInvalid](#assert-invalid)メソッドを使用して、JSONで返されたレスポンスにバリデーションエラーが存在した、**もしくは**エラーがセッションストレージに一時保存されたことを宣言できます。

<a name="assert-session-has-errors-in"></a>
#### assertSessionHasErrorsIn

指定[エラーバッグ](/docs/{{version}}/validation#named-error-bags)内に指定する`$keys`のエラーがセッションに含まれていることを宣言します。`$keys`が連想配列の場合、セッションにはエラーバッグ内の各フィールド(キー)に特定のエラーメッセージ(値)が含まれていることを宣言します。

```php
$response->assertSessionHasErrorsIn($errorBag, $keys = [], $format = null);
```

<a name="assert-session-has-no-errors"></a>
#### assertSessionHasNoErrors

セッションにバリデーションエラーがないことを宣言します。

```php
$response->assertSessionHasNoErrors();
```

<a name="assert-session-doesnt-have-errors"></a>
#### assertSessionDoesntHaveErrors

指定するキーのバリデーションエラーがセッションにないことを宣言します。

```php
$response->assertSessionDoesntHaveErrors($keys = [], $format = null, $errorBag = 'default');
```

> [!NOTE]
> より一般的な[assertValid](#assert-valid)メソッドを使用して、JSONで返されたレスポンスにバリデーションエラーがなく、**かつ**セッションストレージにエラーが一時保存されていないことを宣言できます。

<a name="assert-session-missing"></a>
#### assertSessionMissing

セッションに指定するキーが含まれていないことを宣言します。

```php
$response->assertSessionMissing($key);
```

<a name="assert-session-missing-input"></a>
#### assertSessionMissingInput

セッションの一時保存済み入力配列に、指定した入力キーが存在しないことを宣言します。

```php
$response->assertSessionMissingInput($key);
```

<a name="assert-status"></a>
#### assertStatus

レスポンスに指定HTTPステータスコードがあることを宣言します。

```php
$response->assertStatus($code);
```

<a name="assert-successful"></a>
#### assertSuccessful

レスポンスに成功した(>=200および<300)HTTPステータスコードがあることを宣言します。

```php
$response->assertSuccessful();
```

<a name="assert-too-many-requests"></a>
#### assertTooManyRequests

レスポンスのHTTPステータスコードが、too many requests（429）であることを宣言します。

```php
$response->assertTooManyRequests();
```

<a name="assert-unauthorized"></a>
#### assertUnauthorized

レスポンスに不正な(401)HTTPステータスコードがあることを宣言します。

```php
$response->assertUnauthorized();
```

<a name="assert-unprocessable"></a>
#### assertUnprocessable

レスポンスに未処理のエンティティ(422)HTTPステータスコードがあることを宣言します。

```php
$response->assertUnprocessable();
```

<a name="assert-unsupported-media-type"></a>
#### assertUnsupportedMediaType

レスポンスのHTTPステータスコードが、unsupported media type（415）であることを宣言します。

```php
$response->assertUnsupportedMediaType();
```

<a name="assert-valid"></a>
#### assertValid

レスポンスに指定キーのバリデーションエラーがないことを宣言します。このメソッドは、バリデーションエラーをJSON構造として返す、もしくはバリデーションエラーをセッションへ一時保存しているレスポンスに対する宣言に使用します。

```php
// バリデーションエラーが発生していないことを宣言
$response->assertValid();

// 定キーのバリデーションエラーがないことを宣言
$response->assertValid(['name', 'email']);
```

<a name="assert-invalid"></a>
#### assertInvalid

レスポンスに指定キーのバリデーションエラーがあることを宣言します。このメソッドは、バリデーションエラーをJSON構造として返す、もしくはバリデーションエラーをセッションへ一時保存しているレスポンスに対する宣言に使用します。

```php
$response->assertInvalid(['name', 'email']);
```

特定のキーに特定のバリデーションエラーメッセージがあることを宣言することもできます。その場合、メッセージ全体またはメッセージのごく一部だけを指定できます。

```php
$response->assertInvalid([
    'name' => 'The name field is required.',
    'email' => 'valid email address',
]);
```

指定したフィールドだけにバリデーションエラー起きていることを宣言したい場合は、`assertOnlyInvalid`メソッドを使用します。

```php
$response->assertOnlyInvalid(['name', 'email']);
```

<a name="assert-view-has"></a>
#### assertViewHas

指定するデータの部分がレスポンスビューに含まれていることを宣言します。

```php
$response->assertViewHas($key, $value = null);
```

`assertViewHas`メソッドの２番目の引数にクロージャを渡すと、ビューデータの特定部分に対して検査し、アサートできます。

```php
$response->assertViewHas('user', function (User $user) {
    return $user->name === 'Taylor';
});
```

さらに、ビューデータはレスポンスの配列変数としてアクセスできるため、次のように簡単に検査できます。

```php tab=Pest
expect($response['name'])->toBe('Taylor');
```

```php tab=PHPUnit
$this->assertEquals('Taylor', $response['name']);
```

<a name="assert-view-has-all"></a>
#### assertViewHasAll

レスポンスビューに指定するデータのリストがあることを宣言します。

```php
$response->assertViewHasAll(array $data);
```

このメソッドは、ビューに指定するキーに一致するデータが含まれていることを宣言するために使用できます。

```php
$response->assertViewHasAll([
    'name',
    'email',
]);
```

または、ビューデータが存在し、特定の値を持っていると宣言することもできます。

```php
$response->assertViewHasAll([
    'name' => 'Taylor Otwell',
    'email' => 'taylor@example.com,',
]);
```

<a name="assert-view-is"></a>
#### assertViewIs

指定するビューがルートによって返されたことを宣言します。

```php
$response->assertViewIs($value);
```

<a name="assert-view-missing"></a>
#### assertViewMissing

指定するデータキーが、アプリケーションのレスポンスで返されたビューで使用可能になっていないことを宣言します。

```php
$response->assertViewMissing($key);
```

<a name="authentication-assertions"></a>
### 認証のアサート

Laravelは、アプリケーションの機能テストで利用できるさまざまな認証関連のアサートも提供します。これらのメソッドは、`get`や`post`などのメソッドによって返される`Illuminate\Testing\TestResponse`インスタンスではなく、テストクラス自体で呼び出されることに注意してください。

<a name="assert-authenticated"></a>
#### assertAuthenticated

ユーザーが認証済みであることを宣言します。

```php
$this->assertAuthenticated($guard = null);
```

<a name="assert-guest"></a>
#### assertGuest

ユーザーが認証されていないことを宣言します。

```php
$this->assertGuest($guard = null);
```

<a name="assert-authenticated-as"></a>
#### assertAuthenticatedAs

特定のユーザーが認証済みであることを宣言します。

```php
$this->assertAuthenticatedAs($user, $guard = null);
```

<a name="validation-assertions"></a>
## バリデーションのアサート

Laravelは、リクエストが提供するデータが有効か無効かを確認するために使用する、２つの主要なバリデーションに関連したアサートを提供しています。

<a name="validation-assert-valid"></a>
#### assertValid

レスポンスに指定キーのバリデーションエラーがないことを宣言します。このメソッドは、バリデーションエラーをJSON構造として返す、もしくはバリデーションエラーをセッションへ一時保存しているレスポンスに対する宣言に使用します。

```php
// バリデーションエラーが発生していないことを宣言
$response->assertValid();

// 定キーのバリデーションエラーがないことを宣言
$response->assertValid(['name', 'email']);
```

<a name="validation-assert-invalid"></a>
#### assertInvalid

レスポンスに指定キーのバリデーションエラーがあることを宣言します。このメソッドは、バリデーションエラーをJSON構造として返す、もしくはバリデーションエラーをセッションへ一時保存しているレスポンスに対する宣言に使用します。

```php
$response->assertInvalid(['name', 'email']);
```

特定のキーに特定のバリデーションエラーメッセージがあることを宣言することもできます。その場合、メッセージ全体またはメッセージのごく一部だけを指定できます。

```php
$response->assertInvalid([
    'name' => 'The name field is required.',
    'email' => 'valid email address',
]);
```
