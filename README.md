# AWS Lambda - Knowledge Transfer

Repositório com exemplos práticos de AWS Lambda para Knowledge Transfer.

## Estrutura do Projeto

```
lambdas/
   .localstack/
      init/              # Scripts de inicialização do LocalStack
          01-lambda.sh
          02-lambda.sh
          03-lambda.sh
          04-lambda.sh
          05-lambda.sh
   src/
      01/                # Lambda 01 - Hello World
      02/                # Lambda 02 - S3 Event Trigger
      03/                # Lambda 03 - SQS Queue Trigger
      04/                # Lambda 04 - REST API (Fastify)
      05/                # Lambda 05 - DynamoDB Integration
   docker-compose.yml     # LocalStack configuration
   package.json           # Dependências Node.js
```

## Lambdas Disponíveis

### Lambda 01 - Hello World
- **Tipo**: Invocação direta
- **Descrição**: Lambda básica que demonstra conceitos fundamentais
- **Uso**: `awslocal lambda invoke --function-name 01-lambda --payload '{"name":"Test"}' response.json`
- **Documentação**: [src/01/README.md](src/01/README.md)

### Lambda 02 - S3 Event Trigger
- **Tipo**: Evento S3
- **Descrição**: Processa arquivos quando enviados para bucket S3
- **Bucket**: `lambda-02-bucket`
- **Uso**: `awslocal s3 cp file.txt s3://lambda-02-bucket/`
- **Documentação**: [src/02/README.md](src/02/README.md)

### Lambda 03 - SQS Queue Trigger
- **Tipo**: Fila SQS
- **Descrição**: Processa mensagens de uma fila SQS
- **Fila**: `lambda-03-queue`
- **Uso**: `awslocal sqs send-message --queue-url http://localhost:4566/000000000000/lambda-03-queue --message-body "Hello"`
- **Documentação**: [src/03/README.md](src/03/README.md)

### Lambda 04 - REST API (Fastify)
- **Tipo**: API Gateway + Fastify 5
- **Descrição**: API REST com endpoints GET
- **Endpoints**:
  - `GET /` - Hello World
  - `GET /health` - Health check
- **Uso**: `curl http://localhost:4566/restapis/{API_ID}/prod/_user_request_/`
- **Documentação**: [src/04/README.md](src/04/README.md)

### Lambda 05 - DynamoDB Integration
- **Tipo**: API Gateway + Fastify + DynamoDB
- **Descrição**: CRUD completo com DynamoDB
- **Tabela**: `items-table`
- **Endpoints**:
  - `GET /items` - Lista todos os itens
  - `POST /items` - Cria novo item
  - `GET /health` - Health check
- **Uso**:
  ```bash
  curl -X POST http://localhost:4566/restapis/{API_ID}/prod/_user_request_/items \
    -H "Content-Type: application/json" \
    -d '{"code": 1, "name": "Item"}'
  ```
- **Documentação**: [src/05/README.md](src/05/README.md)

## Requisitos

- Docker
- Docker Compose
- AWS CLI v2
- LocalStack AWS CLI wrapper (awslocal)

## Como Usar

### 1. Iniciar o LocalStack

```bash
docker compose up -d
```

O LocalStack irá automaticamente:
- Subir os serviços AWS (Lambda, S3, SQS, DynamoDB, API Gateway)
- Executar os scripts de inicialização
- Fazer deploy de todas as Lambdas
- Criar recursos necessários (buckets, filas, tabelas, APIs)

### 2. Verificar Status

```bash
# Verificar se LocalStack está rodando
docker ps

# Ver logs
docker logs localstack-main -f

# Verificar health
curl http://localhost:4566/_localstack/health
```

### 3. Listar Lambdas Criadas

```bash
awslocal lambda list-functions
```

### 4. Testar Lambdas

Consulte a documentação específica de cada Lambda na pasta `src/{numero}/README.md`.

## Comandos Úteis

### Lambda

```bash
# Listar funções
awslocal lambda list-functions

# Invocar função
awslocal lambda invoke --function-name 01-lambda --payload '{}' response.json

# Ver logs
awslocal logs tail /aws/lambda/01-lambda --follow

# Atualizar código
awslocal lambda update-function-code --function-name 01-lambda --zip-file fileb://function.zip
```

### S3

```bash
# Listar buckets
awslocal s3 ls

# Upload arquivo
awslocal s3 cp file.txt s3://lambda-02-bucket/

# Listar objetos
awslocal s3 ls s3://lambda-02-bucket/
```

### SQS

```bash
# Listar filas
awslocal sqs list-queues

# Enviar mensagem
awslocal sqs send-message --queue-url http://localhost:4566/000000000000/lambda-03-queue --message-body "Test"

# Receber mensagens
awslocal sqs receive-message --queue-url http://localhost:4566/000000000000/lambda-03-queue
```

### DynamoDB

```bash
# Listar tabelas
awslocal dynamodb list-tables

# Scan tabela
awslocal dynamodb scan --table-name items-table

# Get item
awslocal dynamodb get-item --table-name items-table --key '{"code": {"N": "1"}}'
```

### API Gateway

```bash
# Listar APIs
awslocal apigateway get-rest-apis

# Get API específica
awslocal apigateway get-rest-api --rest-api-id {API_ID}

# Listar recursos
awslocal apigateway get-resources --rest-api-id {API_ID}
```

## Arquitetura

```

                   LocalStack


   Lambda         S3         SQS
   Runtime      Bucket      Queue



     API       DynamoDB
   Gateway      Table



```

## Conceitos Abordados

- Estrutura básica de uma Lambda
- Event-driven architecture
- S3 Event triggers
- SQS Queue processing
- API Gateway integration
- DynamoDB CRUD operations
- Fastify framework para APIs
- Environment variables
- Error handling
- Logging e debugging

## Padrões de Integração

### 1. Invocação Síncrona
- API Gateway → Lambda
- Cliente aguarda resposta
- Timeout: 30 segundos (API Gateway)

### 2. Invocação Assíncrona
- S3 → Lambda
- SQS → Lambda
- Retry automático em caso de falha

### 3. Stream Processing
- DynamoDB Streams → Lambda
- Processamento de mudanças em tempo real

## Troubleshooting

### Lambda não está sendo invocada

```bash
# Verificar se existe
awslocal lambda get-function --function-name 01-lambda

# Verificar logs
awslocal logs tail /aws/lambda/01-lambda

# Verificar permissões
awslocal lambda get-policy --function-name 01-lambda
```

### Erro de módulo não encontrado

```bash
# Reinstalar dependências
docker compose down
docker compose up -d
```

### LocalStack não inicia

```bash
# Ver logs
docker logs localstack-main

# Remover volumes e reiniciar
docker compose down -v
docker compose up -d
```

## Desenvolvimento

### Adicionar Nova Lambda

1. Criar diretório `src/06/`
2. Criar arquivo `index.js`
3. Criar script `06-lambda.sh` em `.localstack/init/`
4. Adicionar documentação `README.md`
5. Reiniciar LocalStack

### Atualizar Código

```bash
# Reiniciar LocalStack para executar scripts novamente
docker compose restart
```

## Persistência de Dados

O LocalStack está configurado com persistência habilitada:
- Dados são salvos em volume Docker `localstack-data`
- Dados persistem entre restarts
- Para limpar: `docker compose down -v`

## Recursos

- [Documentação LocalStack](https://docs.localstack.cloud/)
- [AWS Lambda Documentation](https://docs.aws.amazon.com/lambda/)
- [Fastify Documentation](https://fastify.dev/)
- [AWS SDK v3 Documentation](https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/)
