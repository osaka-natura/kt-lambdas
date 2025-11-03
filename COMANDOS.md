# Comandos Úteis - AWS Lambda LocalStack

Guia rápido com comandos úteis para trabalhar com as Lambdas.

## LocalStack

```bash
# Iniciar
docker compose up -d

# Ver logs
docker logs localstack-main -f

# Parar
docker compose down

# Parar e remover dados
docker compose down -v

# Reiniciar (reexecuta scripts de init)
docker compose restart

# Verificar health
curl http://localhost:4566/_localstack/health
```

## Lambda 01 - Hello World

```bash
# Invocar
awslocal lambda invoke \
  --function-name 01-lambda \
  --cli-binary-format raw-in-base64-out \
  --payload '{"name": "Renato"}' \
  /tmp/response.json && cat /tmp/response.json | jq .

# Ver logs
awslocal logs tail /aws/lambda/01-lambda --follow

# Ver configuração
awslocal lambda get-function-configuration --function-name 01-lambda
```

## Lambda 02 - S3 Event Trigger

```bash
# Criar arquivo de teste
echo "Hello from S3!" > test.txt

# Upload para S3 (dispara a Lambda)
awslocal s3 cp test.txt s3://lambda-02-bucket/

# Upload com caminho
awslocal s3 cp test.txt s3://lambda-02-bucket/uploads/test.txt

# Listar objetos no bucket
awslocal s3 ls s3://lambda-02-bucket/

# Ver logs da Lambda
awslocal logs tail /aws/lambda/02-lambda --follow

# Download de arquivo
awslocal s3 cp s3://lambda-02-bucket/test.txt downloaded.txt
```

## Lambda 03 - SQS Queue Trigger

```bash
# Enviar mensagem simples
awslocal sqs send-message \
  --queue-url http://localhost:4566/000000000000/lambda-03-queue \
  --message-body "Hello from SQS!"

# Enviar mensagem JSON
awslocal sqs send-message \
  --queue-url http://localhost:4566/000000000000/lambda-03-queue \
  --message-body '{"tipo":"pedido","id":123,"valor":99.90}'

# Ver logs da Lambda
awslocal logs tail /aws/lambda/03-lambda --follow

# Ver atributos da fila
awslocal sqs get-queue-attributes \
  --queue-url http://localhost:4566/000000000000/lambda-03-queue \
  --attribute-names All

# Receber mensagem manualmente (sem Lambda)
awslocal sqs receive-message \
  --queue-url http://localhost:4566/000000000000/lambda-03-queue
```

## Lambda 04 - REST API (Fastify)

```bash
# IMPORTANTE: Descubra o API_ID primeiro
API_ID=$(awslocal apigateway get-rest-apis --query "items[?name=='lambda-04-api'].id" --output text)
echo "API ID: $API_ID"

# GET - Root endpoint
curl http://localhost:4566/restapis/$API_ID/prod/_user_request_/

# GET - Health check
curl http://localhost:4566/restapis/$API_ID/prod/_user_request_/health

# Com formatação JSON
curl -s http://localhost:4566/restapis/$API_ID/prod/_user_request_/ | jq .

# Ver logs
awslocal logs tail /aws/lambda/04-lambda --follow

# Ver configuração da API
awslocal apigateway get-rest-api --rest-api-id $API_ID

# Listar recursos da API
awslocal apigateway get-resources --rest-api-id $API_ID
```

## Lambda 05 - DynamoDB Integration

```bash
# IMPORTANTE: Descubra o API_ID primeiro
API_ID=$(awslocal apigateway get-rest-apis --query "items[?name=='lambda-05-api'].id" --output text)
echo "API ID: $API_ID"

# GET - Listar itens (vazio inicialmente)
curl -s http://localhost:4566/restapis/$API_ID/prod/_user_request_/items | jq .

# POST - Criar item
curl -X POST http://localhost:4566/restapis/$API_ID/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 1, "name": "Notebook Dell"}' | jq .

# POST - Criar múltiplos itens
curl -X POST http://localhost:4566/restapis/$API_ID/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 2, "name": "Mouse Logitech"}' | jq .

curl -X POST http://localhost:4566/restapis/$API_ID/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 3, "name": "Teclado Mecânico"}' | jq .

# GET - Listar todos os itens
curl -s http://localhost:4566/restapis/$API_ID/prod/_user_request_/items | jq .

# GET - Health check
curl -s http://localhost:4566/restapis/$API_ID/prod/_user_request_/health | jq .

# Ver logs
awslocal logs tail /aws/lambda/05-lambda --follow

# Scan tabela DynamoDB diretamente
awslocal dynamodb scan --table-name items-table

# Get item específico
awslocal dynamodb get-item \
  --table-name items-table \
  --key '{"code": {"N": "1"}}'

# Delete item
awslocal dynamodb delete-item \
  --table-name items-table \
  --key '{"code": {"N": "1"}}'

# Describe tabela
awslocal dynamodb describe-table --table-name items-table
```

## Comandos Gerais AWS

```bash
# Listar todas as Lambdas
awslocal lambda list-functions --query 'Functions[].FunctionName'

# Listar todos os buckets S3
awslocal s3 ls

# Listar todas as filas SQS
awslocal sqs list-queues

# Listar todas as tabelas DynamoDB
awslocal dynamodb list-tables

# Listar todas as APIs
awslocal apigateway get-rest-apis

# Listar todos os log groups
awslocal logs describe-log-groups

# Ver logs recentes de uma Lambda
awslocal logs tail /aws/lambda/01-lambda --since 5m
```
