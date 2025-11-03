# Lambda 01 - Hello World

Lambda básica que demonstra o conceito fundamental de uma função Lambda.

## Funcionamento

Esta é a Lambda mais simples possível:
- Recebe um evento com parâmetro `name`
- Retorna uma mensagem de saudação personalizada
- Demonstra a estrutura básica de uma função Lambda

## Estrutura do Evento

```json
{
  "name": "World"
}
```

## Resposta

```json
{
  "statusCode": 200,
  "body": "{\"message\":\"Hello, World!\",\"timestamp\":\"2025-11-03T10:30:00.000Z\"}"
}
```

## Configuração no LocalStack

O script `01-lambda.sh` no diretório `.localstack/init/` automaticamente:
1. Faz deploy da Lambda
2. Verifica a configuração

## Teste Manual

### 1. Invocar a Lambda diretamente:

```bash
awslocal lambda invoke \
  --function-name 01-lambda \
  --payload '{"name": "Renato"}' \
  /tmp/response.json && cat /tmp/response.json
```

### 2. Invocar com payload diferente:

```bash
awslocal lambda invoke \
  --function-name 01-lambda \
  --payload '{"name": "Natura"}' \
  /tmp/response.json && cat /tmp/response.json
```

### 3. Invocar sem parâmetro (usa padrão "World"):

```bash
awslocal lambda invoke \
  --function-name 01-lambda \
  --payload '{}' \
  /tmp/response.json && cat /tmp/response.json
```

### 4. Ver logs da Lambda:

```bash
awslocal logs tail /aws/lambda/01-lambda --follow
```

## Estrutura da Função

```javascript
exports.handler = async (event) => {
  const name = event.name || 'World';

  return {
    statusCode: 200,
    body: JSON.stringify({
      message: `Hello, ${name}!`,
      timestamp: new Date().toISOString()
    })
  };
};
```

## Conceitos Fundamentais

### Handler
- **Função handler**: Ponto de entrada da Lambda
- **Parâmetros**: `event`, `context`, `callback` (opcional)
- **Return**: Objeto com statusCode e body

### Event
- Objeto JavaScript com dados da invocação
- Estrutura varia conforme o trigger (API Gateway, S3, SQS, etc)
- Neste caso, evento direto (invocação manual)

### Context
- Informações sobre o ambiente de execução
- Métodos e propriedades úteis:
  - `context.functionName` - Nome da função
  - `context.requestId` - ID único da requisição
  - `context.getRemainingTimeInMillis()` - Tempo restante

### Response
- `statusCode`: Código HTTP (200, 400, 500, etc)
- `body`: String (geralmente JSON stringificado)
- `headers`: Headers HTTP opcionais

## Executar Localmente (Node.js)

```bash
cd src/01
node -e "const handler = require('./index').handler; handler({name: 'Test'}).then(console.log);"
```