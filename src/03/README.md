# Lambda 03 - SQS Queue Trigger

Esta Lambda é acionada automaticamente quando mensagens chegam em uma fila SQS.

## Funcionamento

A função recebe mensagens da fila SQS e exibe:
- Nome da fila
- ID da mensagem
- Data/hora de recebimento
- Conteúdo da mensagem

## Estrutura do Evento SQS

```json
{
  "Records": [
    {
      "messageId": "059f36b4-87a3-44ab-83d2-661975830a7d",
      "receiptHandle": "AQEBwJnKyrHigUMZj6rYigCgxlaS3SLy0a...",
      "body": "Hello from SQS!",
      "attributes": {
        "ApproximateReceiveCount": "1",
        "SentTimestamp": "1545082649183",
        "SenderId": "AIDAIENQZJOLO23YVJ4VO",
        "ApproximateFirstReceiveTimestamp": "1545082649185"
      },
      "messageAttributes": {},
      "md5OfBody": "e4e68fb7bd0e697a0ae8f1bb342846b3",
      "eventSource": "aws:sqs",
      "eventSourceARN": "arn:aws:sqs:us-east-1:123456789012:my-queue",
      "awsRegion": "us-east-1"
    }
  ]
}
```

## Configuração no LocalStack

O script `03-lambda.sh` no diretório `.localstack/init/` automaticamente:
1. Cria a fila SQS
2. Faz deploy da Lambda
3. Configura o event source mapping (trigger)

## Teste Manual

### 1. Enviar mensagem para a fila:

```bash
# Mensagem simples
awslocal sqs send-message \
  --queue-url http://localhost:4566/000000000000/lambda-03-queue \
  --message-body "Hello from SQS!"

# Mensagem JSON
awslocal sqs send-message \
  --queue-url http://localhost:4566/000000000000/lambda-03-queue \
  --message-body '{"tipo":"pedido","id":123,"valor":99.90}'
```

### 2. Ver logs da Lambda:

```bash
awslocal logs tail /aws/lambda/03-lambda --follow
```

## Exemplo de Saída

```
========== SQS MESSAGE RECEIVED ==========

--- Message Details ---
Queue: lambda-03-queue
Message ID: 059f36b4-87a3-44ab-83d2-661975830a7d
Received At: 2025-11-03T10:30:00.000Z

--- Message Content ---
Hello from SQS!

========================================
```

## Configuração de Processamento

Por padrão, a Lambda processa mensagens em lotes:
- **Batch Size**: 10 mensagens (configurável)
- **Batch Window**: 0 segundos (processamento imediato)
- **Max Concurrency**: 2 execuções simultâneas

Para alterar essas configurações:

```bash
awslocal lambda update-event-source-mapping \
  --uuid <mapping-uuid> \
  --batch-size 5 \
  --maximum-batching-window-in-seconds 10
```

## Casos de Uso

1. **Processamento Assíncrono**: Desacoplar processamento pesado da aplicação principal
2. **Integração entre Serviços**: Comunicação entre microserviços
3. **Filas de Trabalho**: Distribuir tarefas para processamento
4. **Event-Driven Architecture**: Reagir a eventos do sistema

## Tratamento de Erros

- Se a Lambda falhar, a mensagem volta para a fila
- Após o número configurado de tentativas, vai para a DLQ (Dead Letter Queue)
- Configure uma DLQ para mensagens que falharem repetidamente

## Boas Práticas

1. **Idempotência**: Processe a mesma mensagem múltiplas vezes sem efeitos colaterais
2. **Timeout**: Configure timeout adequado para processar o batch
3. **Batch Size**: Ajuste baseado no tempo de processamento
4. **DLQ**: Configure Dead Letter Queue para mensagens com falha
5. **Visibilidade**: Ajuste o timeout de visibilidade da fila
6. **Monitoramento**: Monitore métricas como ApproximateAgeOfOldestMessage

## Limitações

- Batch size máximo: 10 mensagens (SQS Standard) ou 10 (SQS FIFO)
- Tamanho máximo da mensagem: 256 KB
- Timeout máximo da Lambda: 15 minutos
- A Lambda processa mensagens em ordem (aproximadamente) para SQS Standard
