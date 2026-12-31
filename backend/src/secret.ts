// Full Base64 payload from Section 5 of the assignment
const ENCODED_SECRET_BASE64 =
  'EAEbZRQXZB5yEBcRCnJrYwU8U3EiZBtYPDMlKlJxMCcqUjQtanhjOSZkLUQ0MWQoXjIoN3hDJixkO1g4LTd4Vj8nZCtSNDBkOlglK2RvGjUiPXhHIyonPRc8LDI9RHEsKnhYPyZkO18wMTB0FyIrKy9ZcSI3eEc0MSc9WSVjJzBWPyQheFEjLCl4QzkmZCtDMDEwdhcEMCF4QyYsZDtYPSw2KxcwLSB4RDksM3hDOSZkPl4/Iih4RzQxJz1ZJWMiN0VxJiU7X3EgKzFZcTYqPFIjYzAwUnEgLDlFJW0=';

export interface SecretResponse {
  configured: boolean;
  decoded: string | null;
  message: string;
}

/**
 * Decodes the Base64-encoded ciphertext by XORing its bytes against the
 * repeating UTF-8 key provided in SECRET_XOR_KEY.
 */
export function decodeSecret(key: string | undefined): SecretResponse {
  const trimmedKey = key?.trim();
  if (!trimmedKey) {
    return {
      configured: false,
      decoded: null,
      message:
        'SECRET_XOR_KEY is not configured in backend/.env. Add the repeating XOR key to decode the hidden feature.',
    };
  }

  const cipherBytes = Buffer.from(ENCODED_SECRET_BASE64, 'base64');
  const keyBytes = Buffer.from(trimmedKey, 'utf8');
  const plainBytes = Buffer.alloc(cipherBytes.length);

  for (let i = 0; i < cipherBytes.length; i++) {
    plainBytes[i] = cipherBytes[i] ^ keyBytes[i % keyBytes.length];
  }

  return {
    configured: true,
    decoded: plainBytes.toString('utf8'),
    message: 'Secret decoded successfully.',
  };
}
