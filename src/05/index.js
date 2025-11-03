const { DynamoDBClient } = require('@aws-sdk/client-dynamodb');
const { DynamoDBDocumentClient, ScanCommand, PutCommand } = require('@aws-sdk/lib-dynamodb');
const fastify = require('fastify');
const awsLambdaFastify = require('@fastify/aws-lambda');

// Configura Cliente DynamoDB
const client = new DynamoDBClient({
  region: process.env.AWS_REGION || 'us-east-1',
  endpoint: process.env.AWS_ENDPOINT_URL || 'http://localhost:4566'
});

const dynamoDB = DynamoDBDocumentClient.from(client);
const TABLE_NAME = process.env.TABLE_NAME || 'items-table';

// Cria aplicação Fastify
const app = fastify({
  logger: true
});

// GET - Lista todos os itens
app.get('/items', async (request, reply) => {
  try {
    const command = new ScanCommand({
      TableName: TABLE_NAME
    });

    const response = await dynamoDB.send(command);

    return {
      success: true,
      count: response.Items.length,
      items: response.Items,
      timestamp: new Date().toISOString()
    };
  } catch (error) {
    reply.code(500);
    return {
      success: false,
      error: error.message,
      timestamp: new Date().toISOString()
    };
  }
});

// POST - Cria novo item
app.post('/items', async (request, reply) => {
  try {
    const { code, name } = request.body;

    // Valida entrada
    if (!code || !name) {
      reply.code(400);
      return {
        success: false,
        error: 'Fields "code" and "name" are required',
        timestamp: new Date().toISOString()
      };
    }

    // Valida se code é um número
    if (typeof code !== 'number') {
      reply.code(400);
      return {
        success: false,
        error: 'Field "code" must be a number',
        timestamp: new Date().toISOString()
      };
    }

    const item = {
      code,
      name,
      createdAt: new Date().toISOString()
    };

    const command = new PutCommand({
      TableName: TABLE_NAME,
      Item: item
    });

    await dynamoDB.send(command);

    reply.code(201);
    return {
      success: true,
      item: item,
      timestamp: new Date().toISOString()
    };
  } catch (error) {
    reply.code(500);
    return {
      success: false,
      error: error.message,
      timestamp: new Date().toISOString()
    };
  }
});

// Verificação de saúde
app.get('/health', async (request, reply) => {
  return {
    status: 'healthy',
    table: TABLE_NAME,
    timestamp: new Date().toISOString()
  };
});

// Exporta handler Lambda
exports.handler = awsLambdaFastify(app);
