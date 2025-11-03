# Lambda 04 - REST API with Fastify

Esta Lambda responde requisições HTTP através de uma REST API usando Fastify 5.

## Funcionamento

A função expõe endpoints HTTP:
- `GET /` - Retorna Hello World com timestamp
- `GET /health` - Health check endpoint

## Rotas Disponíveis

### GET /
Retorna uma mensagem de boas-vindas com timestamp.

**Response:**
```json
{
  "message": "Hello World!",
  "timestamp": "2025-11-03T10:30:00.000Z"
}
```

### GET /health
Endpoint para verificar a saúde da aplicação.

**Response:**
```json
{
  "status": "healthy",
  "timestamp": "2025-11-03T10:30:00.000Z"
}
```

## Arquitetura

A Lambda usa:
- **Fastify 5**: Framework web rápido e eficiente
- **@fastify/aws-lambda**: Adapter para executar Fastify no AWS Lambda
- **API Gateway**: Para rotear requisições HTTP para a Lambda

## Configuração no LocalStack

O script `04-lambda.sh` no diretório `.localstack/init/` automaticamente:
1. Faz deploy da Lambda
2. Cria a API Gateway REST API
3. Configura os recursos e métodos
4. Cria integração com a Lambda
5. Faz deploy da API

## Teste Manual

### 1. Testar o endpoint raiz:

```bash
curl http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/
```

Ou usando a URL simplificada do LocalStack:

```bash
curl http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/
```

### 2. Testar o health check:

```bash
curl http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/health
```

### 3. Ver logs da Lambda:

```bash
awslocal logs tail /aws/lambda/04-lambda --follow
```

