const { S3Client, GetObjectCommand } = require('@aws-sdk/client-s3');

const s3Client = new S3Client({ region: process.env.AWS_REGION || 'us-east-1' });

/**
 * Função Lambda disparada por eventos do S3
 * Exibe informações básicas sobre o evento S3 e o conteúdo do arquivo
 */
exports.handler = async (event, context) => {
  console.log('========== S3 EVENT RECEIVED ==========');

  try {
    // Processa cada registro no evento
    for (const record of event.Records) {
      // Extrai informações do evento S3
      const bucket = record.s3.bucket.name;
      const key = decodeURIComponent(record.s3.object.key.replace(/\+/g, ' '));
      const eventTime = record.eventTime;
      const eventName = record.eventName;

      // Imprime detalhes do evento
      console.log('\n--- Event Details ---');
      console.log('Bucket:', bucket);
      console.log('File:', key);
      console.log('Event Date/Time:', eventTime);
      console.log('Event Type:', eventName);

      // Obtém e exibe o conteúdo do arquivo
      if (eventName.startsWith('ObjectCreated:')) {
        console.log('\n--- File Content ---');
        const content = await getFileContent(bucket, key);
        console.log(content);
      } else {
        console.log('\nFile was deleted or removed');
      }

      console.log('\n========================================');
    }

    return {
      statusCode: 200,
      body: JSON.stringify({ message: 'Event processed successfully' })
    };

  } catch (error) {
    console.error('Error processing S3 event:', error);
    throw error;
  }
};

/**
 * Obtém o conteúdo do arquivo do S3
 */
async function getFileContent(bucket, key) {
  try {
    const command = new GetObjectCommand({
      Bucket: bucket,
      Key: key
    });

    const response = await s3Client.send(command);

    // Converte stream para string
    const chunks = [];
    for await (const chunk of response.Body) {
      chunks.push(chunk);
    }
    const buffer = Buffer.concat(chunks);

    return buffer.toString('utf-8');

  } catch (error) {
    return `Error reading file: ${error.message}`;
  }
}
