-- JASHYL BISHKEK: отдельная отметка для заказов, поступивших вне часов работы.
-- Выполнить один раз в Supabase SQL Editor после основной настройки заказов.
alter table public.orders
  add column if not exists processing_state text not null default 'during_hours';

alter table public.orders
  drop constraint if exists orders_processing_state_check;
alter table public.orders
  add constraint orders_processing_state_check
  check (processing_state in ('during_hours','pending_opening'));

comment on column public.orders.processing_state is
  'Отдельная отметка рабочего окна; не заменяет status. Значения: during_hours, pending_opening.';
