SELECT cron.schedule(
               'refresh-fraud-dashboard',
               '*/10 * * * *',
               $$CALL refresh_fraud_dashboard();$$
       );
