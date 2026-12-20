<?php
use App\Http\Controllers\Api\{AuthController, CatalogController, CourierController, OrderController, ProfileController};
use Illuminate\Support\Facades\Route;

Route::get('config', [CatalogController::class, 'config']);
Route::get('home', [CatalogController::class, 'home']);
Route::get('stores', [CatalogController::class, 'stores']);
Route::get('stores/{id}', [CatalogController::class, 'menu']);
Route::post('register', [AuthController::class, 'register']);
Route::post('login', [AuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function () {
    Route::get('me', [AuthController::class, 'me']);
    Route::post('logout', [AuthController::class, 'logout']);
    Route::get('addresses', [ProfileController::class, 'addresses']);
    Route::post('addresses', [ProfileController::class, 'addAddress']);
    Route::get('wallet', [ProfileController::class, 'wallet']);
    Route::get('notifications', [ProfileController::class, 'notifications']);
    Route::post('apply/courier', [ProfileController::class, 'applyCourier']);
    Route::post('apply/partner', [ProfileController::class, 'applyPartner']);

    Route::post('orders/quote', [OrderController::class, 'quote']);
    Route::get('orders', [OrderController::class, 'index']);
    Route::post('orders', [OrderController::class, 'store']);
    Route::get('orders/{id}', [OrderController::class, 'show']);
    Route::patch('orders/{id}/status', [OrderController::class, 'updateStatus']);
    Route::get('orders/{id}/tracking', [OrderController::class, 'tracking']);

    Route::post('courier/online', [CourierController::class, 'online']);
    Route::get('courier/orders', [CourierController::class, 'available']);
    Route::post('courier/orders/{id}/accept', [CourierController::class, 'accept']);
    Route::post('courier/location', [CourierController::class, 'location']);
});