# Lambda 02 - S3 Event Trigger

Esta Lambda é acionada automaticamente quando eventos ocorrem em um bucket S3 (upload, delete, etc).

## Funcionamento

A função processa eventos do S3 e executa ações baseadas no tipo de arquivo enviado:

- **Imagens**: Detecta e pode acionar pipeline de processamento de imagens
- **JSON**: Detecta arquivos JSON para parsing e validação
- **Texto/CSV**: Detecta arquivos de texto para análise de conteúdo
- **Outros**: Processamento genérico

## Estrutura do Evento S3

```json
{
  "Records": [
    {
      "eventVersion": "2.1",
      "eventSource": "aws:s3",
      "eventName": "ObjectCreated:Put",
      "s3": {
        "bucket": {
          "name": "my-bucket"
        },
        "object": {
          "key": "my-file.txt",
          "size": 1024
        }
      }
    }
  ]
}
```

## Tipos de Eventos Suportados

- `ObjectCreated:Put` - Upload via PUT
- `ObjectCreated:Post` - Upload via POST
- `ObjectCreated:Copy` - Cópia de objeto
- `ObjectRemoved:Delete` - Deleção de objeto
- `ObjectRemoved:DeleteMarkerCreated` - Marcador de deleção

## Configuração no AWS

### 1. Configurar Permissões IAM

A Lambda precisa das seguintes permissões:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "s3:GetObject",
        "s3:ListBucket"
      ],
      "Resource": [
        "arn:aws:s3:::seu-bucket/*",
        "arn:aws:s3:::seu-bucket"
      ]
    },
    {
      "Effect": "Allow",
      "Action": [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents"
      ],
      "Resource": "arn:aws:logs:*:*:*"
    }
  ]
}
```

### 2. Adicionar Trigger do S3

Via AWS Console:
1. Acesse a função Lambda
2. Clique em "Add trigger"
3. Selecione "S3"
4. Configure:
   - **Bucket**: Selecione o bucket
   - **Event type**: ObjectCreated (All) ou específico
   - **Prefix** (opcional): Filtrar por pasta (ex: `uploads/`)
   - **Suffix** (opcional): Filtrar por extensão (ex: `.jpg`)

Via AWS CLI:
```bash
# Adicionar permissão para o S3 invocar a Lambda
aws lambda add-permission \
  --function-name lambda-02 \
  --statement-id s3-trigger \
  --action lambda:InvokeFunction \
  --principal s3.amazonaws.com \
  --source-arn arn:aws:s3:::seu-bucket

# Configurar notificação no bucket
aws s3api put-bucket-notification-configuration \
  --bucket seu-bucket \
  --notification-configuration file://notification.json
```

Arquivo `notification.json`:
```json
{
  "LambdaFunctionConfigurations": [
    {
      "LambdaFunctionArn": "arn:aws:lambda:us-east-1:123456789012:function:lambda-02",
      "Events": ["s3:ObjectCreated:*"],
      "Filter": {
        "Key": {
          "FilterRules": [
            {
              "Name": "prefix",
              "Value": "uploads/"
            },
            {
              "Name": "suffix",
              "Value": ".json"
            }
          ]
        }
      }
    }
  ]
}
```

## Dependências

```json
{
  "dependencies": {
    "@aws-sdk/client-s3": "^3.0.0"
  }
}
```

## Instalação

```bash
npm install
```

## Teste Local

Crie um arquivo `test-event.json`:

```json
{
  "Records": [
    {
      "eventVersion": "2.1",
      "eventSource": "aws:s3",
      "awsRegion": "us-east-1",
      "eventTime": "2025-11-03T10:00:00.000Z",
      "eventName": "ObjectCreated:Put",
      "s3": {
        "bucket": {
          "name": "test-bucket"
        },
        "object": {
          "key": "test-file.json",
          "size": 1024
        }
      }
    }
  ]
}
```

Execute:
```bash
node -e "const handler = require('./index').handler; handler(require('./test-event.json'), {}).then(console.log);"
```

## Exemplos de Uso

### Processar imagens enviadas
- Upload de imagem → Lambda redimensiona/otimiza → Salva em outro bucket

### Processar logs
- Upload de arquivo de log → Lambda analisa e extrai métricas → Salva no DynamoDB

### ETL de dados
- Upload de CSV → Lambda processa e transforma → Envia para data warehouse

### Backup automático
- Upload de arquivo → Lambda cria cópia em outro bucket/região

## Monitoramento

Ver logs:
```bash
aws logs tail /aws/lambda/lambda-02 --follow
```