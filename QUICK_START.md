# Quick Start - AWS Lambda LocalStack

Guia rápido para começar em 5 minutos!

## Pré-requisitos

### Criar alias awslocal

Para facilitar o uso, crie um alias para o AWS CLI apontando para o LocalStack:

```bash
# Linux/macOS (adicione ao ~/.bashrc ou ~/.zshrc)
alias awslocal="aws --endpoint-url=http://localhost:4566"

# Windows PowerShell (adicione ao $PROFILE)
Set-Alias -Name awslocal -Value "aws --endpoint-url=http://localhost:4566"
```

**Aplicar as alterações:**
```bash
# Linux/macOS
source ~/.bashrc  # ou source ~/.zshrc

# Windows PowerShell
. $PROFILE
```

**Alternativa (recomendada):** Instalar o wrapper oficial do LocalStack:
```bash
pip install awscli-local
```

## 1. Iniciar LocalStack

```bash
docker compose up -d
```

Aguarde ~30 segundos. Todas as Lambdas serão criadas automaticamente.

## 2. Testar Lambda 01 - Hello World

```bash
awslocal lambda invoke \
  --function-name 01-lambda \
  --cli-binary-format raw-in-base64-out \
  --payload '{"name": "Teste"}' \
  /tmp/response.json && cat /tmp/response.json | jq .
```

**Resultado esperado:**
```json
{
  "statusCode": 200,
  "body": "{\"message\":\"Olá, Teste! 👋\",\"timestamp\":\"2025-11-03T10:00:00.000Z\"}"
}
```

## 3. Testar Lambda 02 - S3 Event

```bash
# Criar e enviar arquivo
echo "Hello S3!" > test.txt
awslocal s3 cp test.txt s3://lambda-02-bucket/

# Ver logs
awslocal logs tail /aws/lambda/02-lambda
```

## 4. Testar Lambda 03 - SQS Queue

```bash
# Enviar mensagem
awslocal sqs send-message \
  --queue-url http://localhost:4566/000000000000/lambda-03-queue \
  --message-body "Hello SQS!"

# Ver logs
awslocal logs tail /aws/lambda/03-lambda
```

## 5. Testar Lambda 04 - REST API

```bash
# Obter API ID
API_ID=$(awslocal apigateway get-rest-apis --query "items[?name=='lambda-04-api'].id" --output text)

# Testar endpoint
curl http://localhost:4566/restapis/$API_ID/prod/_user_request_/ | jq .
```

**Resultado esperado:**
```json
{
  "message": "Hello World!",
  "timestamp": "2025-11-03T10:00:00.000Z"
}
```

## 6. Testar Lambda 05 - DynamoDB

```bash
# Obter API ID
API_ID=$(awslocal apigateway get-rest-apis --query "items[?name=='lambda-05-api'].id" --output text)

# Criar item
curl -X POST http://localhost:4566/restapis/$API_ID/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 1, "name": "Teste"}' | jq .

# Listar itens
curl http://localhost:4566/restapis/$API_ID/prod/_user_request_/items | jq .
```

## Comandos Úteis

```bash
# Listar todas as Lambdas
awslocal lambda list-functions --query 'Functions[].FunctionName'

# Ver logs de uma Lambda
awslocal logs tail /aws/lambda/01-lambda --follow

# Parar LocalStack
docker compose down
```

## Próximos Passos

- Leia a documentação completa: [README.md](README.md)
- Veja comandos úteis: [COMANDOS.md](COMANDOS.md)
- Explore cada Lambda: `src/{numero}/README.md`

## Troubleshooting

**Lambda não responde?**
```bash
# Verificar se LocalStack está rodando
docker ps

# Ver logs do LocalStack
docker logs localstack-main -f
```

**Erro "Could not connect"?**
```bash
# Aguardar mais tempo e tentar novamente
sleep 30
```

**Recomeçar do zero?**
```bash
docker compose down -v
docker compose up -d
```
