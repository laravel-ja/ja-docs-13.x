# Laravel Cashier (Paddle)

- [イントロダクション](#introduction)
- [Cashierのアップデート](#upgrading-cashier)
- [インストール](#installation)
    - [Paddleサンドボックス](#paddle-sandbox)
- [設定](#configuration)
    - [Billableモデル](#billable-model)
    - [APIキー](#api-keys)
    - [Paddle JS](#paddle-js)
    - [通貨設定](#currency-configuration)
    - [デフォルトモデルのオーバーライド](#overriding-default-models)
- [クイックスタート](#quickstart)
    - [プロダクトの販売](#quickstart-selling-products)
    - [サブスクリプションの販売](#quickstart-selling-subscriptions)
- [チェックアウトセッション](#checkout-sessions)
    - [オーバーレイチェックアウト](#overlay-checkout)
    - [インラインチェックアウト](#inline-checkout)
    - [ゲストの支払い](#guest-checkouts)
- [価格プレビュー](#price-previews)
    - [顧客の価格プレビュー](#customer-price-previews)
    - [割引](#price-discounts)
- [顧客](#customers)
    - [顧客のデフォルト](#customer-defaults)
    - [顧客の取得](#retrieving-customers)
    - [顧客の作成](#creating-customers)
- [サブスクリプション](#subscriptions)
    - [サブスクリプションの作成](#creating-subscriptions)
    - [サブスクリプション状態のチェック](#checking-subscription-status)
    - [サブスクリプションの一回限りの支払い](#subscription-single-charges)
    - [支払い情報の更新](#updating-payment-information)
    - [プランの変更](#changing-plans)
    - [サブスクリプション数量](#subscription-quantity)
    - [複数商品のサブスクリプション](#subscriptions-with-multiple-products)
    - [複数のサブスクリプション](#multiple-subscriptions)
    - [サブスクリプションの一時停止](#pausing-subscriptions)
    - [サブスクリプションのキャンセル](#canceling-subscriptions)
- [サブスクリプションの無料トライアル期間](#subscription-trials)
    - [支払い方法の事前登録](#with-payment-method-up-front)
    - [支払い方法事前登録なし](#without-payment-method-up-front)
    - [トライアルの延長または有効化](#extend-or-activate-a-trial)
- [Paddle Webフックの処理](#handling-paddle-webhooks)
    - [Webフックイベントハンドラの定義](#defining-webhook-event-handlers)
    - [Webフック署名の確認](#verifying-webhook-signatures)
- [一回限りの支払い](#single-charges)
    - [商品の課金](#charging-for-products)
    - [トランザクションの返金](#refunding-transactions)
    - [トランザクションのクレジット](#crediting-transactions)
- [トランザクション](#transactions)
    - [過去と今後の支払い](#past-and-upcoming-payments)
- [テスト](#testing)

<a name="introduction"></a>
## イントロダクション

> [!WARNING]
> このドキュメントは、Cashier Paddle 2.xのPaddle Billing統合について説明しています。Paddle Classicをまだ使用している場合は、[Cashier Paddle 1.x](https://github.com/laravel/cashier-paddle/tree/1.x)を使用してください。

[Laravel Cashier Paddle](https://github.com/laravel/cashier-paddle)は、[Paddle](https://paddle.com)のサブスクリプション課金サービスに対する表現力豊かで流暢なインターフェイスを提供します。書くのが面倒なサブスクリプション課金の定型コードのほとんどを処理します。基本的なサブスクリプション管理に加えて、Cashierは、サブスクリプションの交換、サブスクリプションの「数量」、サブスクリプションの一時停止、キャンセルの猶予期間などを処理できます。

Cashier Paddleを使い始める前に、Paddleの[コンセプトガイド](https://developer.paddle.com/concepts/overview)と[APIドキュメント](https://developer.paddle.com/api-reference/overview)も確認することをおすすめします。

<a name="upgrading-cashier"></a>
## Cashierのアップデート

Cashierの新しいバージョンにアップデートする場合は、[アップグレードガイド](https://github.com/laravel/cashier-paddle/blob/master/UPGRADE.md)をよく確認することが重要です。

<a name="installation"></a>
## インストール

まず、Composerパッケージマネージャを使用して、Paddle用のCashierパッケージをインストールします。

```shell
composer require laravel/cashier-paddle
```

次に、`vendor:publish` Artisanコマンドを使用して、Cashierのマイグレーションファイルをパブリッシュします。

```shell
php artisan vendor:publish --tag="cashier-migrations"
```

次に、アプリケーションのデータベースマイグレーションを実行します。Cashierのマイグレーションは、新しい`customers`テーブルを作成します。さらに、顧客のすべてのサブスクリプションを格納するための新しい`subscriptions`と`subscription_items`テーブルを作成します。最後に、顧客に関連付けられたすべてのPaddleトランザクションを格納するため、新しい`transactions`テーブルを作成します。

```shell
php artisan migrate
```

> [!WARNING]
> CashierがすべてのPaddleイベントを正しく処理するように、[CashierのWebフック処理を設定](#handling-paddle-webhooks)することを忘れないでください。

<a name="paddle-sandbox"></a>
### Paddleサンドボックス

ローカルおよびステージング環境での開発中は、[Paddleサンドボックスアカウントを登録](https://sandbox-login.paddle.com/signup)してください。このアカウントにより、実際の支払いを行わずにアプリケーションをテスト・開発できるサンドボックス環境を利用できます。Paddleの[テストカード番号](https://developer.paddle.com/concepts/payment-methods/credit-debit-card#test-payment-method)を使用して、さまざまな支払いシナリオをシミュレートできます。

Paddleサンドボックス環境を使用する場合は、アプリケーションの`.env`ファイルで`PADDLE_SANDBOX`環境変数を`true`に設定してください。

```ini
PADDLE_SANDBOX=true
```

アプリケーションの開発が完了したら、[Paddleベンダーアカウントに申請](https://paddle.com)できます。アプリケーションを本番環境に配置する前に、Paddleがアプリケーションのドメインを承認する必要があります。

<a name="configuration"></a>
## 設定

<a name="billable-model"></a>
### Billableモデル

Cashierを使用する前に、ユーザーモデルの定義に`Billable`トレイトを追加する必要があります。このトレイトは、サブスクリプションの作成や支払い方法情報の更新など、一般的な課金タスクを実行できるようにする各種メソッドを提供します。

```php
use Laravel\Paddle\Billable;

class User extends Authenticatable
{
    use Billable;
}
```

ユーザー以外に請求対象のエンティティがある場合は、それらのクラスにもトレイトを追加できます。

```php
use Illuminate\Database\Eloquent\Model;
use Laravel\Paddle\Billable;

class Team extends Model
{
    use Billable;
}
```

<a name="api-keys"></a>
### APIキー

次に、アプリケーションの`.env`ファイルでPaddleキーを設定します。Paddle APIキーはPaddleコントロールパネルから取得できます。

```ini
PADDLE_CLIENT_SIDE_TOKEN=your-paddle-client-side-token
PADDLE_API_KEY=your-paddle-api-key
PADDLE_RETAIN_KEY=your-paddle-retain-key
PADDLE_WEBHOOK_SECRET="your-paddle-webhook-secret"
PADDLE_SANDBOX=true
```

`PADDLE_SANDBOX`環境変数は、[Paddleのサンドボックス環境](#paddle-sandbox)を使用している場合は`true`に設定してください。アプリケーションを本番環境にデプロイし、Paddleのライブベンダー環境を使用している場合は、`PADDLE_SANDBOX`変数を`false`に設定してください。

`PADDLE_RETAIN_KEY`は任意であり、[Retain](https://developer.paddle.com/concepts/retain/overview)と組み合わせてPaddleを使用する場合にのみ設定してください。

<a name="paddle-js"></a>
### Paddle JS

Paddleは、Paddleチェックアウトウィジェットを初期化するために独自のJavaScriptライブラリに依存しています。アプリケーションのレイアウトの閉じタグ`</head>`の直前に`@paddleJS` Bladeディレクティブを置くと、JavaScriptライブラリを読み込めます。

```blade
<head>
    ...

    @paddleJS
</head>
```

<a name="currency-configuration"></a>
### 通貨設定

請求書に表示する金額のフォーマットに使用するロケールを指定できます。Cashierは内部で[PHPの`NumberFormatter`クラス](https://www.php.net/manual/en/class.numberformatter.php)を利用して通貨ロケールを設定します。

```ini
CASHIER_CURRENCY_LOCALE=nl_BE
```

> [!WARNING]
> `en`以外のロケールを使用する場合は、`ext-intl` PHP拡張機能がサーバにインストールされ設定されていることを確認してください。

<a name="overriding-default-models"></a>
### デフォルトモデルのオーバーライド

独自のモデルを定義して対応するCashierモデルを拡張することで、Cashierが内部で使用するモデルを自由に拡張できます。

```php
use Laravel\Paddle\Subscription as CashierSubscription;

class Subscription extends CashierSubscription
{
    // ...
}
```

モデルを定義したら、`Laravel\Paddle\Cashier`クラスを使用してカスタムモデルを使うようCashierへ指示できます。通常は、アプリケーションの`App\Providers\AppServiceProvider`クラスの`boot`メソッドでカスタムモデルをCashierへ通知します。

```php
use App\Models\Cashier\Subscription;
use App\Models\Cashier\Transaction;

/**
 * 全アプリケーションサービスの初期起動処理
 */
public function boot(): void
{
    Cashier::useSubscriptionModel(Subscription::class);
    Cashier::useTransactionModel(Transaction::class);
}
```

<a name="quickstart"></a>
## クイックスタート

<a name="quickstart-selling-products"></a>
### プロダクトの販売

> [!NOTE]
> Paddle Checkoutを利用する前に、Paddleダッシュボードで固定価格の商品を定義してください。さらに、[PaddleのWebフック処理を設定](#handling-paddle-webhooks)する必要があります。

アプリケーションで商品とサブスクリプションの課金を提供するのは、敷居が高いと感じるかもしれません。しかし、Cashierと[PaddleのCheckout Overlay](https://developer.paddle.com/concepts/sell/overlay-checkout)があれば、モダンで堅牢な決済統合を簡単に構築できます。

定期的でない一回限りの商品を顧客に課金するには、PaddleのCheckout Overlayを使った決済にCashierを利用します。顧客はそこで支払いの詳細を入力し、購入を確認します。Checkout Overlayで支払いが完了すると、顧客をアプリケーション内で選択した成功URLへリダイレクトします。

```php
use Illuminate\Http\Request;

Route::get('/buy', function (Request $request) {
    $checkout = $request->user()->checkout('pri_deluxe_album')
        ->returnTo(route('dashboard'));

    return view('buy', ['checkout' => $checkout]);
})->name('checkout');
```

上の例でわかるように、Cashierが提供する`checkout`メソッドを利用してチェックアウトオブジェクトを作成し、指定した「価格識別子」で顧客にPaddleのCheckout Overlayを表示します。Paddleを使用する場合、「価格」は[特定の商品に対して定義した価格](https://developer.paddle.com/build/products/create-products-prices)を意味します。

必要に応じて、`checkout`メソッドは自動的にPaddleに顧客を作成し、Paddleの顧客レコードをアプリケーションのデータベースの対応するユーザーと関連付けます。チェックアウトセッションの完了後、顧客を専用の成功ページへリダイレクトし、そこで情報メッセージを表示できます。

`buy`ビューでは、Checkout Overlayを表示するボタンを含めます。`paddle-button` BladeコンポーネントはCashier Paddleに含まれていますが、[オーバーレイチェックアウトを手作業でレンダリング](#manually-rendering-an-overlay-checkout)することもできます。

```html
<x-paddle-button :checkout="$checkout" class="px-8 py-4">
    Buy Product
</x-paddle-button>
```

<a name="providing-meta-data-to-paddle-checkout"></a>
#### Paddle Checkoutへのメタデータ提供

商品を販売する場合、アプリケーションで定義した`Cart`と`Order`モデルを使って、完了した注文と購入した商品を追跡するのが一般的です。購入を完了するためPaddleのCheckout Overlayへ顧客をリダイレクトする際、顧客がアプリケーションへ戻ったときに完了した購入を対応する注文と関連付けられるよう、既存の注文識別子を提供する必要があるかもしれません。

これを行うには、`checkout`メソッドへカスタムデータの配列を渡します。ユーザーがチェックアウト処理を開始したときに、保留中の`Order`をアプリケーション内で作成するとしましょう。この例の`Cart`と`Order`モデルは説明用であり、Cashierが提供するものではないことに注意してください。こうした概念はアプリケーションのニーズに合わせて自由に実装できます。

```php
use App\Models\Cart;
use App\Models\Order;
use Illuminate\Http\Request;

Route::get('/cart/{cart}/checkout', function (Request $request, Cart $cart) {
    $order = Order::create([
        'cart_id' => $cart->id,
        'price_ids' => $cart->price_ids,
        'status' => 'incomplete',
    ]);

    $checkout = $request->user()->checkout($order->price_ids)
        ->customData(['order_id' => $order->id]);

    return view('billing', ['checkout' => $checkout]);
})->name('checkout');
```

上の例でわかるように、ユーザーがチェックアウト処理を開始すると、カート／注文に関連するPaddleの価格識別子をすべて`checkout`メソッドへ渡します。もちろん、顧客がアイテムを追加したときにこれらのアイテムを「ショッピングカート」や注文と関連付けるのはアプリケーションの役割です。また、注文のIDを`customData`メソッド経由でPaddleのCheckout Overlayへ渡します。

もちろん、顧客がチェックアウト処理を終えたら注文を「完了」にしたいと考えるでしょう。これを行うには、PaddleがディスパッチしCashierがイベントとして発行するWebフックをリッスンして、注文情報をデータベースへ保存します。

始めるには、Cashierがディスパッチする`TransactionCompleted`イベントをリッスンします。通常、イベントリスナはアプリケーションの`AppServiceProvider`の`boot`メソッドで登録します。

```php
use App\Listeners\CompleteOrder;
use Illuminate\Support\Facades\Event;
use Laravel\Paddle\Events\TransactionCompleted;

/**
 * 全アプリケーションサービスの初期起動処理
 */
public function boot(): void
{
    Event::listen(TransactionCompleted::class, CompleteOrder::class);
}
```

この例では、`CompleteOrder`リスナは次のようになります。

```php
namespace App\Listeners;

use App\Models\Order;
use Laravel\Paddle\Cashier;
use Laravel\Paddle\Events\TransactionCompleted;

class CompleteOrder
{
    /**
     * 受信したCashier Webフックイベントの処理
     */
    public function handle(TransactionCompleted $event): void
    {
        $orderId = $event->payload['data']['custom_data']['order_id'] ?? null;

        $order = Order::findOrFail($orderId);

        $order->update(['status' => 'completed']);
    }
}
```

[`transaction.completed`イベントに含まれるデータ](https://developer.paddle.com/webhooks/transactions/transaction-completed)について詳しくは、Paddleのドキュメントを参照してください。

<a name="quickstart-selling-subscriptions"></a>
### サブスクリプションの販売

> [!NOTE]
> Paddle Checkoutを利用する前に、Paddleダッシュボードで固定価格の商品を定義してください。さらに、[PaddleのWebフック処理を設定](#handling-paddle-webhooks)する必要があります。

アプリケーションで商品とサブスクリプションの課金を提供するのは、敷居が高いと感じるかもしれません。しかし、Cashierと[PaddleのCheckout Overlay](https://developer.paddle.com/concepts/sell/overlay-checkout)があれば、モダンで堅牢な決済統合を簡単に構築できます。

CashierとPaddleのCheckout Overlayを使ってサブスクリプションを販売する方法を学ぶため、月額（`price_basic_monthly`）と年額（`price_basic_yearly`）プランのある基本的なサブスクリプションサービスを例に考えてみましょう。これら2つの価格は、Paddleダッシュボードで「Basic」商品（`pro_basic`）の下にまとめられます。さらに、サブスクリプションサービスは「Expert」プランを`pro_expert`として提供しているかもしれません。

まず、顧客が私たちのサービスへサブスクリプション登録する方法を見てみましょう。顧客がアプリケーションの料金ページでBasicプランの「登録」ボタンをクリックする場面を想像してみましょう。このボタンは、選択したプランのPaddle Checkout Overlayを呼び出します。始めるには、`checkout`メソッドでチェックアウトセッションを開始します。

```php
use Illuminate\Http\Request;

Route::get('/subscribe', function (Request $request) {
    $checkout = $request->user()->checkout('price_basic_monthly')
        ->returnTo(route('dashboard'));

    return view('subscribe', ['checkout' => $checkout]);
})->name('subscribe');
```

`subscribe`ビューでは、Checkout Overlayを表示するボタンを含めます。`paddle-button` BladeコンポーネントはCashier Paddleに含まれていますが、[オーバーレイチェックアウトを手作業でレンダリング](#manually-rendering-an-overlay-checkout)することもできます。

```html
<x-paddle-button :checkout="$checkout" class="px-8 py-4">
    Subscribe
</x-paddle-button>
```

これで、「登録」ボタンをクリックすると、顧客は支払いの詳細を入力してサブスクリプションを開始できます。（支払い方法によっては処理に数秒かかるものもあるため）サブスクリプションが実際に開始したことを知るには、[CashierのWebフック処理を設定](#handling-paddle-webhooks)する必要があります。

顧客がサブスクリプションを開始できるようになったので、登録済みユーザーだけがアクセスできるようにアプリケーションの一部を制限する必要があります。もちろん、Cashierの`Billable`トレイトが提供する`subscribed`メソッドで、ユーザーの現在のサブスクリプション状態をいつでも判定できます。

```blade
@if ($user->subscribed())
    <p>You are subscribed.</p>
@endif
```

特定の商品や価格にサブスクリプション登録しているかを簡単に判定することもできます。

```blade
@if ($user->subscribedToProduct('pro_basic'))
    <p>You are subscribed to our Basic product.</p>
@endif

@if ($user->subscribedToPrice('price_basic_monthly'))
    <p>You are subscribed to our monthly Basic plan.</p>
@endif
```

<a name="quickstart-building-a-subscribed-middleware"></a>
#### サブスクリプション登録済みミドルウェアの作成

[ミドルウェア](/docs/{{version}}/middleware)を作成し、受信リクエストがサブスクリプション登録済みユーザーからのものか判定できると便利です。このミドルウェアを定義したら、サブスクリプション未登録のユーザーがルートへアクセスできないようにルートへ割り当てられます。

```php
<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class Subscribed
{
    /**
     * 受信リクエストの処理
     */
    public function handle(Request $request, Closure $next): Response
    {
        if (! $request->user()?->subscribed()) {
            // ユーザーを課金ページへリダイレクトし、サブスクリプション登録を促す…
            return redirect('/subscribe');
        }

        return $next($request);
    }
}
```

ミドルウェアを定義したら、ルートへ割り当てます。

```php
use App\Http\Middleware\Subscribed;

Route::get('/dashboard', function () {
    // ...
})->middleware([Subscribed::class]);
```

<a name="quickstart-allowing-customers-to-manage-their-billing-plan"></a>
#### 顧客に請求プランを管理させる

もちろん、顧客はサブスクリプションプランを別の商品や「ティア」に変更したくなるかもしれません。上の例では、顧客が月額サブスクリプションから年額サブスクリプションへ変更できるようにしたくなります。そのためには、以下のルートへ誘導するボタンのようなものを実装する必要があります。

```php
use Illuminate\Http\Request;

Route::put('/subscription/{price}/swap', function (Request $request, $price) {
    $user->subscription()->swap($price); // この例では、"$price"は"price_basic_yearly"

    return redirect()->route('dashboard');
})->name('subscription.swap');
```

プランの交換に加えて、顧客がサブスクリプションをキャンセルできるようにする必要もあります。プランの交換と同様に、次のルートへ誘導するボタンを用意します。

```php
use Illuminate\Http\Request;

Route::put('/subscription/cancel', function (Request $request, $price) {
    $user->subscription()->cancel();

    return redirect()->route('dashboard');
})->name('subscription.cancel');
```

これで、サブスクリプションは請求期間の終了時にキャンセルされます。

> [!NOTE]
> CashierのWebフック処理を設定しておけば、CashierはPaddleから届くWebフックを検査して、アプリケーションのCashier関連データベーステーブルを自動的に同期し続けます。たとえば、Paddleダッシュボード経由で顧客のサブスクリプションをキャンセルすると、Cashierは対応するWebフックを受け取り、アプリケーションのデータベースでそのサブスクリプションを「canceled」としてマークします。

<a name="checkout-sessions"></a>
## チェックアウトセッション

顧客への課金操作のほとんどは、Paddleの[Checkout Overlayウィジェット](https://developer.paddle.com/build/checkout/build-overlay-checkout)か[インラインチェックアウト](https://developer.paddle.com/build/checkout/build-branded-inline-checkout)を使った「チェックアウト」で行います。

Paddleでチェックアウト決済を処理する前に、Paddleのチェックアウト設定ダッシュボードでアプリケーションの[デフォルト支払いリンク](https://developer.paddle.com/build/transactions/default-payment-link#set-default-link)を定義する必要があります。

<a name="overlay-checkout"></a>
### オーバーレイチェックアウト

Checkout Overlayウィジェットを表示する前に、Cashierでチェックアウトセッションを生成する必要があります。チェックアウトセッションは、実行すべき課金処理をチェックアウトウィジェットへ伝えます。

```php
use Illuminate\Http\Request;

Route::get('/buy', function (Request $request) {
    $checkout = $user->checkout('pri_34567')
        ->returnTo(route('dashboard'));

    return view('billing', ['checkout' => $checkout]);
});
```

Cashierには、`paddle-button` [Bladeコンポーネント](/docs/{{version}}/blade#components)が含まれています。チェックアウトセッションをこのコンポーネントへ「プロパティ」として渡せます。このボタンをクリックすると、Paddleのチェックアウトウィジェットが表示されます。

```html
<x-paddle-button :checkout="$checkout" class="px-8 py-4">
    Subscribe
</x-paddle-button>
```

デフォルトでは、Paddleのデフォルトスタイルでウィジェットを表示します。`data-theme='light'`属性のような[Paddleがサポートする属性](https://developer.paddle.com/paddlejs/html-data-attributes)をコンポーネントへ追加して、ウィジェットをカスタマイズできます。

```html
<x-paddle-button :checkout="$checkout" class="px-8 py-4" data-theme="light">
    Subscribe
</x-paddle-button>
```

Paddleのチェックアウトウィジェットは非同期です。ユーザーがウィジェット内でサブスクリプションを作成すると、PaddleはアプリケーションへWebフックを送信し、アプリケーションのデータベースのサブスクリプション状態を正しく更新できます。そのため、Paddleからの状態変化に対応できるよう、[Webフックを正しく設定](#handling-paddle-webhooks)することが重要です。

> [!WARNING]
> サブスクリプションの状態変更後、対応するWebフックの受信までの遅延は通常わずかですが、チェックアウト完了直後にユーザーのサブスクリプションがすぐ利用できるとは限らないことを考慮して、アプリケーション側で対処してください。

<a name="manually-rendering-an-overlay-checkout"></a>
#### オーバーレイチェックアウトを手作業でレンダリング

Laravelの組込みBladeコンポーネントを使わずに、オーバーレイチェックアウトを手作業でレンダリングすることもできます。始めるには、[前の例で示したように](#overlay-checkout)チェックアウトセッションを生成します。

```php
use Illuminate\Http\Request;

Route::get('/buy', function (Request $request) {
    $checkout = $user->checkout('pri_34567')
        ->returnTo(route('dashboard'));

    return view('billing', ['checkout' => $checkout]);
});
```

次に、Paddle.jsを使ってチェックアウトを初期化します。この例では、`paddle_button`クラスを割り当てたリンクを作成します。Paddle.jsはこのクラスを検出し、リンクをクリックするとオーバーレイチェックアウトを表示します。

```blade
<?php
$items = $checkout->getItems();
$customer = $checkout->getCustomer();
$custom = $checkout->getCustomData();
?>

<a
    href='#!'
    class='paddle_button'
    data-items='{!! json_encode($items) !!}'
    @if ($customer) data-customer-id='{{ $customer->paddle_id }}' @endif
    @if ($custom) data-custom-data='{{ json_encode($custom) }}' @endif
    @if ($returnUrl = $checkout->getReturnUrl()) data-success-url='{{ $returnUrl }}' @endif
>
    Buy Product
</a>
```

<a name="inline-checkout"></a>
### インラインチェックアウト

Paddleの「オーバーレイ」スタイルのチェックアウトウィジェットを使いたくない場合、Paddleにはウィジェットをインラインで表示するオプションもあります。この方法ではチェックアウトのHTMLフィールドを調整できませんが、ウィジェットをアプリケーション内に埋め込めます。

インラインチェックアウトをすぐに始められるよう、Cashierには`paddle-checkout` Bladeコンポーネントが含まれています。始めるには、[チェックアウトセッションを生成](#overlay-checkout)します。

```php
use Illuminate\Http\Request;

Route::get('/buy', function (Request $request) {
    $checkout = $user->checkout('pri_34567')
        ->returnTo(route('dashboard'));

    return view('billing', ['checkout' => $checkout]);
});
```

次に、チェックアウトセッションをコンポーネントの`checkout`属性へ渡します。

```blade
<x-paddle-checkout :checkout="$checkout" class="w-full" />
```

インラインチェックアウトコンポーネントの高さを調整するには、Bladeコンポーネントへ`height`属性を渡します。

```blade
<x-paddle-checkout :checkout="$checkout" class="w-full" height="500" />
```

インラインチェックアウトのカスタマイズオプションの詳細については、Paddleの[インラインチェックアウトのガイド](https://developer.paddle.com/build/checkout/build-branded-inline-checkout)と[利用可能なチェックアウト設定](https://developer.paddle.com/build/checkout/set-up-checkout-default-settings)を参照してください。

<a name="manually-rendering-an-inline-checkout"></a>
#### インラインチェックアウトを手作業でレンダリング

Laravelの組込みBladeコンポーネントを使わずに、インラインチェックアウトを手作業でレンダリングすることもできます。始めるには、[前の例で示したように](#inline-checkout)チェックアウトセッションを生成します。

```php
use Illuminate\Http\Request;

Route::get('/buy', function (Request $request) {
    $checkout = $user->checkout('pri_34567')
        ->returnTo(route('dashboard'));

    return view('billing', ['checkout' => $checkout]);
});
```

次に、Paddle.jsを使ってチェックアウトを初期化します。この例では[Alpine.js](https://github.com/alpinejs/alpine)を使って示しますが、独自のフロントエンドスタックに合わせて自由に修正できます。

```blade
<?php
$options = $checkout->options();

$options['settings']['frameTarget'] = 'paddle-checkout';
$options['settings']['frameInitialHeight'] = 366;
?>

<div class="paddle-checkout" x-data="{}" x-init="
    Paddle.Checkout.open(@json($options));
">
</div>
```

<a name="guest-checkouts"></a>
### ゲストの支払い

アプリケーションのアカウントを必要としないユーザー向けにチェックアウトセッションを作成する必要がある場合があります。その場合は、`guest`メソッドを使用します。

```php
use Illuminate\Http\Request;
use Laravel\Paddle\Checkout;

Route::get('/buy', function (Request $request) {
    $checkout = Checkout::guest(['pri_34567'])
        ->returnTo(route('home'));

    return view('billing', ['checkout' => $checkout]);
});
```

次に、チェックアウトセッションを[Paddleボタン](#overlay-checkout)または[インラインチェックアウト](#inline-checkout)のBladeコンポーネントへ渡します。

<a name="price-previews"></a>
## 価格プレビュー

Paddleでは通貨ごとに価格をカスタマイズできるため、実質的に国ごとに異なる価格を設定できます。Cashier Paddleでは、`previewPrices`メソッドを使ってこれらすべての価格を取得できます。このメソッドは、価格を取得したい価格IDを受け取ります。

```php
use Laravel\Paddle\Cashier;

$prices = Cashier::previewPrices(['pri_123', 'pri_456']);
```

通貨はリクエストのIPアドレスに基づいて決まります。ただし、必要に応じて価格を取得する特定の国を指定できます。

```php
use Laravel\Paddle\Cashier;

$prices = Cashier::previewPrices(['pri_123', 'pri_456'], ['address' => [
    'country_code' => 'BE',
    'postal_code' => '1234',
]]);
```

価格を取得した後は、自由に表示できます。

```blade
<ul>
    @foreach ($prices as $price)
        <li>{{ $price->product['name'] }} - {{ $price->total() }}</li>
    @endforeach
</ul>
```

小計価格と税額を別々に表示することもできます。

```blade
<ul>
    @foreach ($prices as $price)
        <li>{{ $price->product['name'] }} - {{ $price->subtotal() }} (+ {{ $price->tax() }} tax)</li>
    @endforeach
</ul>
```

詳しくは、[価格プレビューに関するPaddleのAPIドキュメント](https://developer.paddle.com/api-reference/pricing-preview/preview-prices)を確認してください。

<a name="customer-price-previews"></a>
### 顧客の価格プレビュー

ユーザーがすでに顧客であり、その顧客に適用する価格を表示したい場合は、顧客インスタンスから直接価格を取得できます。

```php
use App\Models\User;

$prices = User::find(1)->previewPrices(['pri_123', 'pri_456']);
```

Cashierは内部でユーザーの顧客IDを使用し、その通貨建てで価格を取得します。たとえば、米国在住のユーザーには米ドルで、ベルギー在住のユーザーにはユーロで価格が表示されます。一致する通貨が見つからない場合は、商品のデフォルト通貨を使用します。商品やサブスクリプションプランのすべての価格は、Paddleコントロールパネルでカスタマイズできます。

<a name="price-discounts"></a>
### 割引

割引後の価格を表示することもできます。`previewPrices`メソッドを呼び出すとき、`discount_id`オプションで割引IDを指定します。

```php
use Laravel\Paddle\Cashier;

$prices = Cashier::previewPrices(['pri_123', 'pri_456'], [
    'discount_id' => 'dsc_123'
]);
```

次に、計算した価格を表示します。

```blade
<ul>
    @foreach ($prices as $price)
        <li>{{ $price->product['name'] }} - {{ $price->total() }}</li>
    @endforeach
</ul>
```

<a name="customers"></a>
## 顧客

<a name="customer-defaults"></a>
### 顧客のデフォルト

Cashierでは、チェックアウトセッションを作成するときに顧客へ設定する便利なデフォルトを定義できます。これらのデフォルトを設定すると、顧客のメールアドレスや名前を事前に入力できるため、顧客はすぐにチェックアウトウィジェットの支払い部分へ進めます。デフォルトは、Billableモデルの以下のメソッドをオーバーライドして設定します。

```php
/**
 * Paddleに関連付ける顧客名の取得
 */
public function paddleName(): string|null
{
    return $this->name;
}

/**
 * Paddleに関連付ける顧客のメールアドレスの取得
 */
public function paddleEmail(): string|null
{
    return $this->email;
}
```

Cashierが[チェックアウトセッション](#checkout-sessions)を生成するすべての操作は、これらのデフォルトを使用します。

<a name="retrieving-customers"></a>
### 顧客の取得

`Cashier::findBillable`メソッドを使うと、Paddleの顧客IDで顧客を取得できます。このメソッドはBillableモデルのインスタンスを返します。

```php
use Laravel\Paddle\Cashier;

$user = Cashier::findBillable($customerId);
```

<a name="creating-customers"></a>
### 顧客の作成

サブスクリプションを開始せずにPaddleの顧客を作成したい場合があります。その場合は`createAsCustomer`メソッドを使用します。

```php
$customer = $user->createAsCustomer();
```

このメソッドは`Laravel\Paddle\Customer`のインスタンスを返します。Paddleに顧客を作成した後は、後日サブスクリプションを開始できます。任意の`$options`配列を渡して、[Paddle APIがサポートする顧客作成パラメータ](https://developer.paddle.com/api-reference/customers/create-customer)を追加できます。

```php
$customer = $user->createAsCustomer($options);
```

<a name="subscriptions"></a>
## サブスクリプション

<a name="creating-subscriptions"></a>
### サブスクリプションの作成

サブスクリプションを作成するには、まずデータベースからBillableモデルのインスタンスを取得します。これは通常`App\Models\User`のインスタンスです。モデルのインスタンスを取得したら、`subscribe`メソッドを使ってそのモデルのチェックアウトセッションを作成します。

```php
use Illuminate\Http\Request;

Route::get('/user/subscribe', function (Request $request) {
    $checkout = $request->user()->subscribe($premium = 'pri_123', 'default')
        ->returnTo(route('home'));

    return view('billing', ['checkout' => $checkout]);
});
```

`subscribe`メソッドの第1引数は、ユーザーがサブスクリプション登録する具体的な価格です。この値はPaddleの価格の識別子に対応している必要があります。`returnTo`メソッドは、ユーザーがチェックアウトを正常に完了した後にリダイレクトするURLを受け取ります。`subscribe`メソッドの第2引数は、サブスクリプションの内部「タイプ」です。アプリケーションが単一のサブスクリプションのみを提供する場合は、これを`default`または`primary`と呼びます。このサブスクリプションタイプはアプリケーション内部でのみ使用するもので、ユーザーに表示するためのものではありません。また、スペースを含めてはならず、サブスクリプションを作成した後は決して変更しないでください。

また、`customData`メソッドを使って、サブスクリプションに関するカスタムメタデータの配列を渡すこともできます。

```php
$checkout = $request->user()->subscribe($premium = 'pri_123', 'default')
    ->customData(['key' => 'value'])
    ->returnTo(route('home'));
```

サブスクリプションのチェックアウトセッションを作成したら、Cashier Paddleに含まれる`paddle-button` [Bladeコンポーネント](#overlay-checkout)へそのチェックアウトセッションを渡します。

```blade
<x-paddle-button :checkout="$checkout" class="px-8 py-4">
    Subscribe
</x-paddle-button>
```

ユーザーがチェックアウトを終えると、Paddleは`subscription_created` Webフックをディスパッチします。CashierはこのWebフックを受け取り、顧客のサブスクリプションを設定します。すべてのWebフックをアプリケーションが正しく受信・処理できるように、[Webフック処理を正しく設定](#handling-paddle-webhooks)してください。

<a name="checking-subscription-status"></a>
### サブスクリプション状態のチェック

ユーザーがアプリケーションへサブスクリプション登録すると、さまざまな便利なメソッドでそのサブスクリプション状態を確認できます。まず、`subscribed`メソッドは、サブスクリプションが現在トライアル期間内であっても、ユーザーが有効なサブスクリプションを持っていれば`true`を返します。

```php
if ($user->subscribed()) {
    // ...
}
```

アプリケーションが複数のサブスクリプションを提供している場合は、`subscribed`メソッドを呼び出すときにサブスクリプションを指定できます。

```php
if ($user->subscribed('default')) {
    // ...
}
```

`subscribed`メソッドは[ルートミドルウェア](/docs/{{version}}/middleware)の優れた候補にもなり、ユーザーのサブスクリプション状態に基づいてルートとコントローラへのアクセスをフィルタリングできます。

```php
<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureUserIsSubscribed
{
    /**
     * 受信リクエストの処理
     *
     * @param  \Closure(\Illuminate\Http\Request): (\Symfony\Component\HttpFoundation\Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->user() && ! $request->user()->subscribed()) {
            // このユーザーは、課金していない顧客…
            return redirect('/billing');
        }

        return $next($request);
    }
}
```

ユーザーがまだ無料トライアル期間内であるかどうかを確認したい場合は、`onTrial`メソッドを使用します。このメソッドは、ユーザーがまだ無料トライアル期間中であるという警告をユーザーに表示する必要があるかどうかを判断するのに役立ちます。

```php
if ($user->subscription()->onTrial()) {
    // ...
}
```

`subscribedToPrice`メソッドは、ユーザーが指定したPaddle価格IDに基づいて特定のプランへサブスクリプション登録しているかを判定するために使用します。この例では、ユーザーの`default`サブスクリプションが月額価格にアクティブに登録されているかを判定します。

```php
if ($user->subscribedToPrice($monthly = 'pri_123', 'default')) {
    // ...
}
```

`recurring`メソッドは、ユーザーがアクティブなサブスクリプションに現在加入しており、トライアル期間や猶予期間をもう過ぎているかを判定するために使用します。

```php
if ($user->subscription()->recurring()) {
    // ...
}
```

<a name="canceled-subscription-status"></a>
#### キャンセルしたサブスクリプションの状態

ユーザーがかつてアクティブなサブスクリプション会員であったが、そのサブスクリプションをキャンセルしたかを判定するには、`canceled`メソッドを使用します。

```php
if ($user->subscription()->canceled()) {
    // ...
}
```

また、ユーザーがサブスクリプションをキャンセルしたが、サブスクリプションが完全に期限切れになるまで「猶予期間」にあるかどうかも判定できます。たとえば、3月10日に期限切れになる予定だったサブスクリプションを3月5日にキャンセルした場合、ユーザーは3月10日まで「猶予期間」にあります。また、この期間中は`subscribed`メソッドが引き続き`true`を返します。

```php
if ($user->subscription()->onGracePeriod()) {
    // ...
}
```

<a name="past-due-status"></a>
#### 期限超過の状態

サブスクリプションの支払いに失敗すると、そのサブスクリプションは`past_due`になります。この状態にあるサブスクリプションは、顧客が支払い情報を更新するまでアクティブになりません。サブスクリプションインスタンスの`pastDue`メソッドを使って、サブスクリプションが期限超過かどうかを判定できます。

```php
if ($user->subscription()->pastDue()) {
    // ...
}
```

サブスクリプションが期限超過の場合、ユーザーへ[支払い情報を更新する](#updating-payment-information)よう指示してください。

`past_due`の状態でもサブスクリプションを有効とみなしたい場合は、Cashierが提供する`keepPastDueSubscriptionsActive`メソッドを使用します。通常、このメソッドは`AppServiceProvider`の`register`メソッドで呼び出します。

```php
use Laravel\Paddle\Cashier;

/**
 * 全アプリケーションサービスの登録
 */
public function register(): void
{
    Cashier::keepPastDueSubscriptionsActive();
}
```

> [!WARNING]
> サブスクリプションが`past_due`状態の間は、顧客が支払い情報を更新するまで変更できません。そのため、サブスクリプションが`past_due`状態のときは`swap`メソッドと`updateQuantity`メソッドが例外を投げます。

<a name="subscription-scopes"></a>
#### サブスクリプションのスコープ

ほとんどのサブスクリプション状態はクエリスコープとしても利用できるため、特定の状態にあるサブスクリプションはデータベースから簡単にクエリできます。

```php
// 有効なサブスクリプションをすべて取得…
$subscriptions = Subscription::query()->valid()->get();

// ユーザーがキャンセルしたサブスクリプションをすべて取得
$subscriptions = $user->subscriptions()->canceled()->get();
```

使用可能なスコープの完全なリストは、以下のとおりです。

```php
Subscription::query()->valid();
Subscription::query()->onTrial();
Subscription::query()->expiredTrial();
Subscription::query()->notOnTrial();
Subscription::query()->active();
Subscription::query()->recurring();
Subscription::query()->pastDue();
Subscription::query()->paused();
Subscription::query()->notPaused();
Subscription::query()->onPausedGracePeriod();
Subscription::query()->notOnPausedGracePeriod();
Subscription::query()->canceled();
Subscription::query()->notCanceled();
Subscription::query()->onGracePeriod();
Subscription::query()->notOnGracePeriod();
```

<a name="subscription-single-charges"></a>
### サブスクリプションの一回限りの支払い

サブスクリプションの一回限りの支払いでは、サブスクリプションに加えて、サブスクリプション契約者へ一回限りの追加課金ができます。`charge`メソッドを呼び出すとき、1つまたは複数の価格IDを指定する必要があります。

```php
// 単一の価格を課金…
$response = $user->subscription()->charge('pri_123');

// 複数の価格を一度に課金…
$response = $user->subscription()->charge(['pri_123', 'pri_456']);
```

`charge`メソッドは、サブスクリプションの次の請求期間まで実際に顧客へ課金しません。顧客にすぐ請求したい場合は、代わりに`chargeAndInvoice`メソッドを使用します。

```php
$response = $user->subscription()->chargeAndInvoice('pri_123');
```

<a name="updating-payment-information"></a>
### 支払い情報の更新

Paddleはサブスクリプションごとに支払い方法を常に保存します。サブスクリプションのデフォルト支払い方法を更新したい場合は、サブスクリプションモデルの`redirectToUpdatePaymentMethod`メソッドを使って、顧客をPaddleがホストする支払い方法更新ページへリダイレクトしてください。

```php
use Illuminate\Http\Request;

Route::get('/update-payment-method', function (Request $request) {
    $user = $request->user();

    return $user->subscription()->redirectToUpdatePaymentMethod();
});
```

ユーザーが情報の更新を終えると、Paddleは`subscription_updated` Webフックをディスパッチし、アプリケーションのデータベースのサブスクリプション詳細を更新します。

<a name="changing-plans"></a>
### プランの変更

ユーザーがアプリケーションへサブスクリプション登録した後、新しいサブスクリプションプランに変更したくなる場合があります。ユーザーのサブスクリプションプランを更新するには、Paddleの価格の識別子をサブスクリプションの`swap`メソッドへ渡します。

```php
use App\Models\User;

$user = User::find(1);

$user->subscription()->swap($premium = 'pri_456');
```

次の請求サイクルを待たずにプランを交換してすぐに請求したい場合は、`swapAndInvoice`メソッドを使用します。

```php
$user = User::find(1);

$user->subscription()->swapAndInvoice($premium = 'pri_456');
```

<a name="prorations"></a>
#### 比例按分

デフォルトで、Paddleはプランを交換するときに料金を比例按分します。`noProrate`メソッドを使用すると、料金を比例按分せずにサブスクリプションを更新できます。

```php
$user->subscription('default')->noProrate()->swap($premium = 'pri_456');
```

比例按分を無効にして顧客へすぐに請求したい場合は、`noProrate`と組み合わせて`swapAndInvoice`メソッドを使用します。

```php
$user->subscription('default')->noProrate()->swapAndInvoice($premium = 'pri_456');
```

または、サブスクリプションの変更について顧客へ請求しない場合は、`doNotBill`メソッドを使用します。

```php
$user->subscription('default')->doNotBill()->swap($premium = 'pri_456');
```

Paddleの比例按分ポリシーの詳細については、Paddleの[比例按分ドキュメント](https://developer.paddle.com/concepts/subscriptions/proration)を参照してください。

<a name="subscription-quantity"></a>
### サブスクリプション数量

サブスクリプションが「数量」の影響を受けることがあります。たとえば、プロジェクト管理アプリケーションでは、1プロジェクトあたり月額10ドルを請求するかもしれません。サブスクリプションの数量を簡単に増減するには、`incrementQuantity`メソッドと`decrementQuantity`メソッドを使用します。

```php
$user = User::find(1);

$user->subscription()->incrementQuantity();

// サブスクリプションの現在の数量に５を加算
$user->subscription()->incrementQuantity(5);

$user->subscription()->decrementQuantity();

// サブスクリプションの現在の数量から５を減算
$user->subscription()->decrementQuantity(5);
```

または、`updateQuantity`メソッドを使用して特定の数量を設定することもできます。

```php
$user->subscription()->updateQuantity(10);
```

`noProrate`メソッドを使用すると、料金を比例按分せずにサブスクリプションの数量を更新できます。

```php
$user->subscription()->noProrate()->updateQuantity(10);
```

<a name="quantities-for-subscription-with-multiple-products"></a>
#### 複数商品サブスクリプション時の数量

サブスクリプションが[複数商品を持つサブスクリプション](#subscriptions-with-multiple-products)であれば、数量を増加／減少させたい価格のIDを増分／減分メソッドの第２引数へ渡す必要があります。

```php
$user->subscription()->incrementQuantity(1, 'price_chat');
```

<a name="subscriptions-with-multiple-products"></a>
### 複数商品のサブスクリプション

[複数商品のサブスクリプション](https://developer.paddle.com/build/subscriptions/add-remove-products-prices-addons)では、単一のサブスクリプションに複数の請求商品を割り当てられます。たとえば、基本サブスクリプション料金が月額10ドルで、ライブチャットのアドオン商品を月額15ドルで追加提供するカスタマーサービス向け「ヘルプデスク」アプリケーションを構築しているとします。

サブスクリプションのチェックアウトセッションを作成するとき、`subscribe`メソッドの第1引数に価格の配列を渡して、指定したサブスクリプションへ複数の商品を指定できます。

```php
use Illuminate\Http\Request;

Route::post('/user/subscribe', function (Request $request) {
    $checkout = $request->user()->subscribe([
        'price_monthly',
        'price_chat',
    ]);

    return view('billing', ['checkout' => $checkout]);
});
```

上の例では、顧客の`default`サブスクリプションへ2つの価格を関連付けます。どちらの価格もそれぞれの請求間隔で請求されます。必要に応じて、価格ごとに特定の数量を示すキー／値の連想配列を渡せます。

```php
$user = User::find(1);

$checkout = $user->subscribe(['price_monthly', 'price_chat' => 5]);
```

既存のサブスクリプションへ別の価格を追加する場合は、サブスクリプションの`swap`メソッドを使用する必要があります。`swap`メソッドを呼び出すときは、サブスクリプションの現在の価格と数量も含めてください。

```php
$user = User::find(1);

$user->subscription()->swap(['price_chat', 'price_original' => 2]);
```

上の例は新しい価格を追加しますが、顧客には次の請求サイクルまでその価格を請求しません。顧客へすぐに請求したい場合は、`swapAndInvoice`メソッドを使用します。

```php
$user->subscription()->swapAndInvoice(['price_chat', 'price_original' => 2]);
```

`swap`メソッドで削除したい価格を省略すると、サブスクリプションから価格を削除できます。

```php
$user->subscription()->swap(['price_original' => 2]);
```

> [!WARNING]
> サブスクリプションの最後の価格は削除できません。代わりに、単にサブスクリプションをキャンセルしてください。

<a name="multiple-subscriptions"></a>
### 複数のサブスクリプション

Paddleでは顧客が複数のサブスクリプションを同時に持てます。たとえば、水泳とウェイトリフティングのサブスクリプションを提供するジムを運営し、各サブスクリプションに異なる料金を設定できます。もちろん、顧客はどちらか一方、または両方のプランへ登録できます。

アプリケーションでサブスクリプションを作成するとき、`subscribe`メソッドの第2引数でサブスクリプションのタイプを指定します。タイプは、ユーザーが開始するサブスクリプションの種類を表す任意の文字列です。

```php
use Illuminate\Http\Request;

Route::post('/swimming/subscribe', function (Request $request) {
    $checkout = $request->user()->subscribe($swimmingMonthly = 'pri_123', 'swimming');

    return view('billing', ['checkout' => $checkout]);
});
```

この例は、顧客に月ごとの水泳サブスクリプションを開始しました。しかし、彼らは後で年間サブスクリプションに変更したいと思うかもしれません。顧客のサブスクリプションを調整するときは、単純に`swimming`サブスクリプションの価格を交換できます。

```php
$user->subscription('swimming')->swap($swimmingYearly = 'pri_456');
```

もちろん、完全に解約することも可能です。

```php
$user->subscription('swimming')->cancel();
```

<a name="pausing-subscriptions"></a>
### サブスクリプションの一時停止

サブスクリプションを一時停止するには、ユーザーのサブスクリプションの`pause`メソッドを呼び出します。

```php
$user->subscription()->pause();
```

サブスクリプションを一時停止すると、Cashierはデータベースの`paused_at`カラムを自動的に設定します。このカラムは、`paused`メソッドがいつ`true`を返し始めるかを判定するために使用します。たとえば、顧客が3月1日にサブスクリプションを一時停止しても、サブスクリプションの再請求が予定されていたのが3月5日だった場合、`paused`メソッドは3月5日まで`false`を返し続けます。これは、ユーザーが通常、請求サイクルの終わりまでアプリケーションを使い続けられるためです。

デフォルトでは、Cashierは顧客が支払い済みの残りの期間を使えるよう、次の請求間隔で一時停止します。サブスクリプションをすぐに一時停止したい場合は、`pauseNow`メソッドを使用します。

```php
$user->subscription()->pauseNow();
```

`pauseUntil`メソッドを使用すると、指定した時点までサブスクリプションを一時停止できます。

```php
$user->subscription()->pauseUntil(now()->plus(months: 1));
```

または、`pauseNowUntil`メソッドを使用して、指定した時点までサブスクリプションをすぐに一時停止します。

```php
$user->subscription()->pauseNowUntil(now()->plus(months: 1));
```

`onPausedGracePeriod`メソッドを使って、ユーザーがサブスクリプションを一時停止しているが、まだ「猶予期間」にあるかどうかを判定できます。

```php
if ($user->subscription()->onPausedGracePeriod()) {
    // ...
}
```

一時停止中のサブスクリプションを再開するには、サブスクリプションの`resume`メソッドを呼び出します。

```php
$user->subscription()->resume();
```

> [!WARNING]
> サブスクリプションは一時停止中に変更できません。別のプランへ交換したり数量を更新したりする場合は、先にサブスクリプションを再開する必要があります。

<a name="canceling-subscriptions"></a>
### サブスクリプションのキャンセル

サブスクリプションをキャンセルするには、ユーザーのサブスクリプションで`cancel`メソッドを呼び出します。

```php
$user->subscription()->cancel();
```

サブスクリプションをキャンセルすると、Cashierはデータベースの`ends_at`カラムを自動的に設定します。このカラムは、`subscribed`メソッドがいつ`false`を返し始めるかを判定するために使用します。たとえば、顧客が3月1日にサブスクリプションをキャンセルしても、サブスクリプションの終了が3月5日予定だった場合、`subscribed`メソッドは3月5日まで`true`を返し続けます。これは、ユーザーが通常、請求サイクルの終わりまでアプリケーションを使い続けられるためです。

`onGracePeriod`メソッドを使用して、ユーザーがサブスクリプションをキャンセルしたが、まだ「猶予期間」にあるかどうかを判断できます。

```php
if ($user->subscription()->onGracePeriod()) {
    // ...
}
```

サブスクリプションをすぐにキャンセルしたい場合は、サブスクリプションの`cancelNow`メソッドを呼び出します。

```php
$user->subscription()->cancelNow();
```

猶予期間にあるサブスクリプションのキャンセルを止めるには、`stopCancelation`メソッドを呼び出します。

```php
$user->subscription()->stopCancelation();
```

> [!WARNING]
> Paddleのサブスクリプションはキャンセル後に再開できません。顧客がサブスクリプションを再開したい場合は、新しいサブスクリプションを作成する必要があります。

<a name="subscription-trials"></a>
## サブスクリプションの無料トライアル期間

<a name="with-payment-method-up-front"></a>
### 支払い方法の事前登録

支払い方法の情報を事前に収集したうえで顧客にトライアル期間を提供したい場合は、顧客が登録する価格にPaddleダッシュボードでトライアル期間を設定します。その後、通常どおりチェックアウトセッションを開始します。

```php
use Illuminate\Http\Request;

Route::get('/user/subscribe', function (Request $request) {
    $checkout = $request->user()
        ->subscribe('pri_monthly')
        ->returnTo(route('home'));

    return view('billing', ['checkout' => $checkout]);
});
```

アプリケーションが`subscription_created`イベントを受け取ると、Cashierはアプリケーションのデータベース内のサブスクリプションレコードにトライアル期間の終了日を設定し、その日付まで顧客への請求を開始しないようPaddleに指示します。

> [!WARNING]
> 無料トライアル期間の終了日より前に顧客がそのサブスクリプションをキャンセルしなかった場合、無料トライアル期間の終了時にすぐ課金されるため、無料トライアル期間の終了日をユーザーに必ず通知する必要があります。

ユーザーインスタンスの`onTrial`メソッドを使って、ユーザーがトライアル期間内かどうかを判定できます。

```php
if ($user->onTrial()) {
    // ...
}
```

既存のトライアル期間が切れているかを判断するには、`hasExpiredTrial`メソッドを使用します。

```php
if ($user->hasExpiredTrial()) {
    // ...
}
```

ユーザーが特定のサブスクリプションタイプのトライアル中かどうかを判定するには、`onTrial`または`hasExpiredTrial`メソッドへタイプを渡します。

```php
if ($user->onTrial('default')) {
    // ...
}

if ($user->hasExpiredTrial('default')) {
    // ...
}
```

<a name="without-payment-method-up-front"></a>
### 支払い方法事前登録なし

ユーザーの支払い方法情報を事前に収集せずにトライアル期間を提供したい場合は、ユーザーに紐付く顧客レコードの`trial_ends_at`カラムを、希望するトライアル終了日に設定します。これは通常、ユーザー登録時に行います。

```php
use App\Models\User;

$user = User::create([
    // ...
]);

$user->createAsCustomer([
    'trial_ends_at' => now()->plus(days: 10)
]);
```

Cashierはこの種のトライアルを、既存のサブスクリプションに関連付けられていないため「ジェネリックトライアル」と呼びます。`User`インスタンスの`onTrial`メソッドは、現在日付が`trial_ends_at`の値より過去であれば`true`を返します。

```php
if ($user->onTrial()) {
    // ユーザーはトライアル期間内…
}
```

ユーザーに実際のサブスクリプションを作成する準備ができたら、通常どおり`subscribe`メソッドを使用します。

```php
use Illuminate\Http\Request;

Route::get('/user/subscribe', function (Request $request) {
    $checkout = $request->user()
        ->subscribe('pri_monthly')
        ->returnTo(route('home'));

    return view('billing', ['checkout' => $checkout]);
});
```

ユーザーの無料トライアル終了日を取得するには、`trialEndsAt`メソッドを使用します。このメソッドは、ユーザーがトライアル中の場合はCarbon日付インスタンスを返し、そうでない場合は`null`を返します。デフォルト以外の特定のサブスクリプションのトライアル終了日を取得する場合は、オプションのサブスクリプションタイプパラメータを渡すこともできます。

```php
if ($user->onTrial('default')) {
    $trialEndsAt = $user->trialEndsAt();
}
```

ユーザーが「ジェネリック」トライアル期間内にあり、まだ実際のサブスクリプションを作成していないことを判定したい場合は、`onGenericTrial`メソッドを使用します。

```php
if ($user->onGenericTrial()) {
    // ユーザーは「ジェネリック」トライアル期間内…
}
```

<a name="extend-or-activate-a-trial"></a>
### トライアルの延長または有効化

サブスクリプションの既存トライアル期間を延長するには、`extendTrial`メソッドを呼び出し、トライアルを終了する時点を指定します。

```php
$user->subscription()->extendTrial(now()->plus(days: 5));
```

または、サブスクリプションの`activate`メソッドを呼び出してトライアルを終了し、サブスクリプションをすぐに有効にできます。

```php
$user->subscription()->activate();
```

<a name="handling-paddle-webhooks"></a>
## PaddleのWebフックの処理

PaddleはWebフックを通じてさまざまなイベントをアプリケーションへ通知できます。デフォルトでは、Cashierサービスプロバイダが、CashierのWebフックコントローラを指すルートを登録します。このコントローラは、受信するすべてのWebフックリクエストを処理します。

デフォルトでは、このコントローラは、失敗した課金が多すぎるサブスクリプションのキャンセル、サブスクリプションの更新、支払い方法の変更を自動的に処理します。しかし後述するように、このコントローラを拡張して任意のPaddle Webフックイベントを処理できます。

アプリケーションがPaddle Webフックを処理できるように、[PaddleコントロールパネルでWebフックURLを設定](https://vendors.paddle.com/notifications-v2)してください。デフォルトで、CashierのWebフックコントローラは`/paddle/webhook`のURLパスへ応答します。Paddleコントロールパネルで有効にすべきWebフックの完全なリストは、次のとおりです。

- 顧客の更新
- トランザクションの完了
- トランザクションの更新
- サブスクリプションの作成
- サブスクリプションの更新
- サブスクリプションの一時停止
- サブスクリプションのキャンセル

> [!WARNING]
> 受信リクエストを、Cashierに含まれる[Webフック署名の確認](/docs/{{version}}/cashier-paddle#verifying-webhook-signatures)ミドルウェアで保護してください。

<a name="webhooks-csrf-protection"></a>
#### WebフックとCSRF保護

PaddleのWebフックはLaravelの[CSRF保護](/docs/{{version}}/csrf)をバイパスする必要があるため、Laravelが受信するPaddle WebフックのCSRFトークンを検証しようとしないことを確認してください。これを行うには、アプリケーションの`bootstrap/app.php`ファイルでCSRF保護から`paddle/*`を除外します。

```php
->withMiddleware(function (Middleware $middleware): void {
    $middleware->preventRequestForgery(except: [
        'paddle/*',
    ]);
})
```

<a name="webhooks-local-development"></a>
#### Webフックとローカル開発

ローカル開発中にPaddleがアプリケーションへWebフックを送信できるようにするには、[Ngrok](https://ngrok.com/)や[Expose](https://expose.dev/docs/introduction)などのサイト共有サービス経由でアプリケーションを公開する必要があります。[Laravel Sail](/docs/{{version}}/sail)を使ってローカルでアプリケーションを開発している場合は、Sailの[サイト共有コマンド](/docs/{{version}}/sail#sharing-your-site)を使用できます。

<a name="defining-webhook-event-handlers"></a>
### Webフックイベントハンドラの定義

Cashierは、課金失敗時のサブスクリプションのキャンセルや、その他の一般的なPaddle Webフックを自動的に処理します。ただし、追加で処理したいWebフックイベントがある場合は、Cashierがディスパッチする次のイベントをリッスンします。

- `Laravel\Paddle\Events\WebhookReceived`
- `Laravel\Paddle\Events\WebhookHandled`

どちらのイベントにも、Paddle Webフックの完全なペイロードが含まれています。たとえば、`transaction.billed` Webフックを処理したい場合は、そのイベントを処理する[リスナ](/docs/{{version}}/events#defining-listeners)を登録します。

```php
<?php

namespace App\Listeners;

use Laravel\Paddle\Events\WebhookReceived;

class PaddleEventListener
{
    /**
     * 受信したPaddle Webフックの処理
     */
    public function handle(WebhookReceived $event): void
    {
        if ($event->payload['event_type'] === 'transaction.billed') {
            // 受信イベントの処理…
        }
    }
}
```

Cashierはまた、受信したWebフックの種類ごとに専用のイベントも発行します。Paddleからの完全なペイロードに加えて、Billableモデル、サブスクリプション、レシートなど、Webフックの処理に使用した関連モデルも含まれます。

<div class="content-list" markdown="1">

- `Laravel\Paddle\Events\CustomerUpdated`
- `Laravel\Paddle\Events\TransactionCompleted`
- `Laravel\Paddle\Events\TransactionUpdated`
- `Laravel\Paddle\Events\SubscriptionCreated`
- `Laravel\Paddle\Events\SubscriptionUpdated`
- `Laravel\Paddle\Events\SubscriptionPaused`
- `Laravel\Paddle\Events\SubscriptionCanceled`

</div>

アプリケーションの`.env`ファイルで`CASHIER_WEBHOOK`環境変数を定義すると、デフォルトの組込みWebフックルートをオーバーライドできます。この値にはWebフックルートの完全なURLを指定し、Paddleコントロールパネルで設定したURLと一致させる必要があります。

```ini
CASHIER_WEBHOOK=https://example.com/my-paddle-webhook-url
```

<a name="verifying-webhook-signatures"></a>
### Webフック署名の確認

Webフックを保護するには、[PaddleのWebフック署名](https://developer.paddle.com/webhooks/signature-verification)を使用できます。Cashierには、受信したPaddle Webフックリクエストが有効であることを検証するミドルウェアが自動的に含まれています。

Webフックの確認を有効にするには、アプリケーションの`.env`ファイルで`PADDLE_WEBHOOK_SECRET`環境変数が定義されていることを確認してください。WebフックシークレットはPaddleアカウントのダッシュボードから取得できます。

<a name="single-charges"></a>
## 一回限りの支払い

<a name="charging-for-products"></a>
### 商品の課金

顧客へ商品の購入を開始したい場合は、Billableモデルインスタンスの`checkout`メソッドを使って、購入用のチェックアウトセッションを生成します。`checkout`メソッドは、1つまたは複数の価格IDを受け取ります。必要に応じて、連想配列を使って購入する商品の数量を指定できます。

```php
use Illuminate\Http\Request;

Route::get('/buy', function (Request $request) {
    $checkout = $request->user()->checkout(['pri_tshirt', 'pri_socks' => 5]);

    return view('buy', ['checkout' => $checkout]);
});
```

チェックアウトセッションを生成した後は、Cashierが提供する`paddle-button` [Bladeコンポーネント](#overlay-checkout)を使って、ユーザーにPaddleのチェックアウトウィジェットを表示し、購入を完了してもらえます。

```blade
<x-paddle-button :checkout="$checkout" class="px-8 py-4">
    Buy
</x-paddle-button>
```

チェックアウトセッションには`customData`メソッドがあり、基盤となるトランザクション作成へ任意のカスタムデータを渡せます。カスタムデータを渡すときに利用できるオプションの詳細は、[Paddleのドキュメント](https://developer.paddle.com/build/transactions/custom-data)を参照してください。

```php
$checkout = $user->checkout('pri_tshirt')
    ->customData([
        'custom_option' => $value,
    ]);
```

<a name="refunding-transactions"></a>
### トランザクションの返金

トランザクションを返金すると、返金額を購入時に使用した顧客の支払い方法へ戻します。Paddleの購入を返金する必要がある場合は、`Cashier\Paddle\Transaction`モデルの`refund`メソッドを使用します。このメソッドは、第1引数に理由、返金する1つ以上の価格IDを、任意の金額とともに連想配列で受け取ります。`transactions`メソッドを使って、指定したBillableモデルのトランザクションを取得できます。

たとえば、価格`pri_123`と`pri_456`の特定のトランザクションを返金したいとします。`pri_123`は全額返金し、`pri_456`は2ドルだけ返金したい場合は、次のようにします。

```php
use App\Models\User;

$user = User::find(1);

$transaction = $user->transactions()->first();

$response = $transaction->refund('Accidental charge', [
    'pri_123', // この価格を全額返金…
    'pri_456' => 200, // この価格を一部のみ返金…
]);
```

上の例は、トランザクションの特定の明細を返金します。トランザクション全体を返金したい場合は、理由だけを指定します。

```php
$response = $transaction->refund('Accidental charge');
```

返金の詳細については、[Paddleの返金ドキュメント](https://developer.paddle.com/build/transactions/create-transaction-adjustments)を参照してください。

> [!WARNING]
> 返金は処理を完了する前に、必ずPaddleの承認を受ける必要があります。

<a name="crediting-transactions"></a>
### トランザクションのクレジット

返金と同様に、トランザクションへクレジットを付与することもできます。トランザクションにクレジットを付与すると、顧客の残高へ資金が追加され、今後の購入に使用できます。クレジットの付与は手作業で回収したトランザクションにのみ行え、サブスクリプションのような自動回収のトランザクションには行えません。Paddleがサブスクリプションのクレジットを自動で処理するためです。

```php
$transaction = $user->transactions()->first();

// 特定の明細を全額クレジット…
$response = $transaction->credit('Compensation', 'pri_123');
```

詳しくは、[クレジットに関するPaddleのドキュメント](https://developer.paddle.com/build/transactions/create-transaction-adjustments)を参照してください。

> [!WARNING]
> クレジットは、手作業で回収したトランザクションにのみ適用できます。自動で回収されたトランザクションは、Paddleが自らクレジットを付与します。

<a name="transactions"></a>
## トランザクション

`transactions`プロパティを使うと、Billableモデルのトランザクションの配列を簡単に取得できます。

```php
use App\Models\User;

$user = User::find(1);

$transactions = $user->transactions;
```

トランザクションは商品や購入に対する支払いを表し、請求書を伴います。アプリケーションのデータベースには、完了したトランザクションのみを保存します。

顧客のトランザクションを一覧表示するときは、トランザクションインスタンスのメソッドを使って関連する支払い情報を表示できます。たとえば、すべてのトランザクションをテーブルで一覧表示し、ユーザーが任意の請求書を簡単にダウンロードできるようにすると良いでしょう。

```html
<table>
    @foreach ($transactions as $transaction)
        <tr>
            <td>{{ $transaction->billed_at->toFormattedDateString() }}</td>
            <td>{{ $transaction->total() }}</td>
            <td>{{ $transaction->tax() }}</td>
            <td><a href="{{ route('download-invoice', $transaction->id) }}" target="_blank">Download</a></td>
        </tr>
    @endforeach
</table>
```

`download-invoice`ルートは次のようになります。

```php
use Illuminate\Http\Request;
use Laravel\Paddle\Transaction;

Route::get('/download-invoice/{transaction}', function (Request $request, Transaction $transaction) {
    return $transaction->redirectToInvoicePdf();
})->name('download-invoice');
```

<a name="past-and-upcoming-payments"></a>
### 過去と今後の支払い

定期的なサブスクリプションの顧客の過去または今後の支払いを取得・表示するには、`lastPayment`メソッドと`nextPayment`メソッドを使用します。

```php
use App\Models\User;

$user = User::find(1);

$subscription = $user->subscription();

$lastPayment = $subscription->lastPayment();
$nextPayment = $subscription->nextPayment();
```

これらのメソッドはどちらも`Laravel\Paddle\Payment`のインスタンスを返しますが、`lastPayment`はまだWebフックがまだトランザクションを同期していない場合に`null`を返し、`nextPayment`は請求サイクルが終了した場合（サブスクリプションがキャンセルされた場合など）に`null`を返します。

```blade
Next payment: {{ $nextPayment->amount() }} due on {{ $nextPayment->date()->format('d/m/Y') }}
```

<a name="testing"></a>
## テスト

テスト中は、統合が期待どおり動作することを確認するため、課金フローを手作業でテストしてください。

CI環境内で実行するテストを含む自動テストでは、[LaravelのHTTPクライアント](/docs/{{version}}/http-client#testing)を使ってPaddleへのHTTP呼び出しを偽装できます。Paddleからの実際のレスポンスをテストするものではありませんが、PaddleのAPIを実際に呼び出さずにアプリケーションをテストする方法を提供します。
