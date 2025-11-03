# Roteiro - Knowledge Transfer: AWS Lambda

**Duração total**: 30 minutos

---

## 1. Conceitos Fundamentais (5 min)

### AWS Lambda
- **Serverless computing**: Você escreve código, AWS gerencia infraestrutura
- **Event-driven**: Código executa em resposta a eventos
- **Pay-per-use**: Paga apenas pelo tempo de execução
- **Auto-scaling**: Escala automaticamente

**Casos de uso**: APIs, processamento de arquivos, filas, webhooks

### LocalStack
- **Emulador AWS local** que roda na sua máquina via Docker
- **Vantagens**: Sem custos, deploy instantâneo, desenvolvimento offline
- **Serviços**: Lambda, S3, SQS, DynamoDB, API Gateway

---

## 2. Demo Prática - Exemplos Progressivos (20 min)

### Lambda 01 - Hello World (3 min)
**Handler básico, event, response**

```bash
awslocal lambda invoke --function-name 01-lambda \
  --payload '{"name":"Test"}' response.json
```

---

### Lambda 02 - S3 Event Trigger (3 min)
**Event-driven: Upload → S3 → Lambda**

Caso de uso: Validação de CSV, resize de imagens

```bash
awslocal s3 cp arquivo.txt s3://lambda-02-bucket/
```

---

### Lambda 03 - SQS Queue (3 min)
**Processamento assíncrono com retry automático**

Caso de uso: Envio de emails, notificações

```bash
awslocal sqs send-message \
  --queue-url http://localhost:4566/000000000000/lambda-03-queue \
  --message-body "Hello"
```

---

### Lambda 04 - REST API (4 min)
**API Gateway + Lambda + Fastify**

Endpoints: `GET /`, `GET /health`

Caso de uso: Backend serverless

```bash
curl http://localhost:4566/restapis/{API_ID}/prod/_user_request_/
```

---

### Lambda 05 - DynamoDB CRUD (4 min)
**API + Persistência**

Operações: `POST /items`, `GET /items`

```bash
curl -X POST http://localhost:4566/restapis/{API_ID}/prod/_user_request_/items \
  -H "Content-Type: application/json" \
  -d '{"code": 1, "name": "Item A"}'
```

---

### Padrões de Integração (3 min)

**Síncrona**: API Gateway → Cliente espera resposta (30s timeout)

**Assíncrona**: S3, SNS → Fire-and-forget, retry automático

**Stream**: SQS → Processamento em lote

---

## 3. Hands-on - Subir Ambiente (5 min)

```bash
# 1. Iniciar LocalStack
docker compose up -d

# 2. Verificar saúde
curl http://localhost:4566/_localstack/health

# 3. Listar lambdas
awslocal lambda list-functions

# 4. Testar Lambda 01
awslocal lambda invoke --function-name 01-lambda \
  --payload '{"name":"KT"}' response.json && cat response.json

# 5. Testar S3
echo "test" > test.txt
awslocal s3 cp test.txt s3://lambda-02-bucket/

# 6. Ver logs
awslocal logs tail /aws/lambda/01-lambda
```

---

## 4. Wrap-up (restante do tempo)

### Conceitos Importantes
- **Cold Start**: Primeira invocação demora mais (~1-5s)
- **Warm Start**: Invocações seguintes são rápidas (~ms)
- **Limitações**: 15 min timeout, 6 MB payload
- **Monitoramento**: CloudWatch Logs/Metrics (AWS real)

### Questões Comuns

**Q: Lambda é sempre a melhor opção?**
Não. Workloads constantes podem ser mais baratos em EC2/ECS.

**Q: Como fazer deploy em produção?**
Serverless Framework, AWS SAM, CDK, Terraform, ou Console.

**Q: Como debuggar?**
CloudWatch Logs (produção), LocalStack (local).

**Q: Quanto custa?**
~$0.20 por 1M requests. Free tier: 1M requests/mês.

---