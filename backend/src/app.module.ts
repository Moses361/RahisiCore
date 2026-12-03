import { StocktakesModule } from './stocktakes/stocktakes.module.js';
import { ReportsModule } from './reports/reports.module.js';
import { StockTransfersModule } from './stock-transfers/stock-transfers.module.js';
import { ExpensesModule } from './expenses/expenses.module.js';
import { CustomersModule } from './customers/customers.module.js';
import { SalesModule } from './sales/sales.module.js';
import { PurchasingModule } from './purchasing/purchasing.module.js';
import { SuppliersModule } from './suppliers/suppliers.module.js';
import { AdminModule } from './admin/admin.module.js';
import { NotificationsModule } from './notifications/notifications.module.js';
import { ScheduleModule } from '@nestjs/schedule';
import { SubscriptionsModule } from './subscriptions/subscriptions.module.js';
import { InventoryModule } from './inventory/inventory.module.js';
import { ProductsModule } from './products/products.module.js';
import { BranchesModule } from './branches/branches.module.js';
import { BusinessesModule } from './businesses/businesses.module.js';
import { AuthModule } from './auth/auth.module.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { Module } from '@nestjs/common';
import { createObserveModule } from '@nestjs/observe';
import { AppController } from './app.controller.js';
import { AppService } from './app.service.js';

export const { ObserveModule, ObserveInstrument } = createObserveModule();

@Module({
  imports: [
    ReportsModule,
    StockTransfersModule,
    StocktakesModule,
    ExpensesModule,
    CustomersModule,
    SalesModule,
    PurchasingModule,
    SuppliersModule,
    AdminModule,
    ScheduleModule.forRoot(),
    NotificationsModule,
    SubscriptionsModule,
    InventoryModule,
    AuthModule,
    PrismaModule,
    BusinessesModule,
    BranchesModule,
    ProductsModule, // Distributed tracing, auto-correlated logs, request/job metrics, error
    // telemetry, alarms, and more — out of the box. Sign up at https://observe.nestjs.com,
    // then run `npx @nestjs/observe link` to write your key pair into .env.
    ObserveModule.forRoot({
      appKey: process.env.OBSERVE_APP_KEY ?? 'YOUR_APP_KEY',
      appSecret: process.env.OBSERVE_APP_SECRET ?? 'YOUR_APP_SECRET',
      serviceId: 'backend',
    }),
  ],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
