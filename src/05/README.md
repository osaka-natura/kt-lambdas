# Lambda 05 - DynamoDB Integration

Esta Lambda integra com DynamoDB para gerenciar itens através de uma REST API.

## Funcionamento

A função expõe endpoints HTTP para CRUD no DynamoDB:
- `GET /items` - Lista todos os itens
- `POST /items` - Cria um novo item
- `GET /health` - Health check

## Estrutura da Tabela DynamoDB

**Nome da Tabela:** `items-table`

**Schema:**
- `code` (Number) - Chave primária (Partition Key)
- `name` (String) - Nome do item
- `createdAt` (String) - Timestamp de criação (ISO 8601)

## Rotas Disponíveis

### GET /items
Lista todos os itens da tabela.

**Response (200):**
```json
{
  "success": true,
  "count": 2,
  "items": [
    {
      "code": 1,
      "name": "Item 1",
      "createdAt": "2025-11-03T10:30:00.000Z"
    },
    {
      "code": 2,
      "name": "Item 2",
      "createdAt": "2025-11-03T10:31:00.000Z"
    }
  ],
  "timestamp": "2025-11-03T10:32:00.000Z"
}
```

### POST /items
Cria um novo item na tabela.

**Request Body:**
```json
{
  "code": 1,
  "name": "Meu Item"
}
```

**Validações:**
- `code`: obrigatório, deve ser um número
- `name`: obrigatório, deve ser uma string

**Response (201):**
```json
{
  "success": true,
  "item": {
    "code": 1,
    "name": "Meu Item",
    "createdAt": "2025-11-03T10:30:00.000Z"
  },
  "timestamp": "2025-11-03T10:30:00.000Z"
}
```

**Response (400) - Validação:**
```json
{
  "success": false,
  "error": "Fields \"code\" and \"name\" are required",
  "timestamp": "2025-11-03T10:30:00.000Z"
}
```

### GET /health
Endpoint para verificar a saúde da aplicação.

**Response:**
```json
{
  "status": "healthy",
  "table": "items-table",
  "timestamp": "2025-11-03T10:30:00.000Z"
}
```

## Configuração no LocalStack

O script `05-lambda.sh` no diretório `.localstack/init/` automaticamente:
1. Cria a tabela DynamoDB
2. Faz deploy da Lambda
3. Cria a API Gateway REST API
4. Configura os recursos e métodos
5. Cria integração com a Lambda
6. Faz deploy da API

## Teste Manual

### 1. Criar um item:

```bash
curl -X POST http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 1, "name": "Produto A"}'
```

### 2. Listar todos os itens:

```bash
curl http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/items
```

### 3. Verificar saúde:

```bash
curl http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/health
```

### 4. Verificar dados direto no DynamoDB:

```bash
awslocal dynamodb scan --table-name items-table
```

## Variáveis de Ambiente

- `TABLE_NAME` - Nome da tabela DynamoDB (padrão: `items-table`)
- `AWS_REGION` - Região AWS (padrão: `us-east-1`)
- `AWS_ENDPOINT_URL` - Endpoint do DynamoDB (padrão: `http://localhost:4566`)

## Exemplos de Uso

### Criar múltiplos itens:

```bash
# Item 1
curl -X POST http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 1, "name": "Notebook"}'

# Item 2
curl -X POST http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 2, "name": "Mouse"}'

# Item 3
curl -X POST http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 3, "name": "Teclado"}'
```

### Atualizar um item (usando PUT com mesmo code):

```bash
curl -X POST http://localhost:4566/restapis/YOUR_API_ID/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 1, "name": "Notebook Dell"}'
```

## Operações DynamoDB

### Listar itens direto no DynamoDB:

```bash
awslocal dynamodb scan --table-name items-table
```

### Buscar item específico:

```bash
awslocal dynamodb get-item \
  --table-name items-table \
  --key '{"code": {"N": "1"}}'
```

### Deletar item:

```bash
awslocal dynamodb delete-item \
  --table-name items-table \
  --key '{"code": {"N": "1"}}'
```
