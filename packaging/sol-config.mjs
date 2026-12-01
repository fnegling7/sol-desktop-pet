import { createHash } from 'node:crypto';
import path from 'node:path';

export function solConfigPath(appDir) {
  const normalized = path.resolve(appDir).replace(/[\\/]$/, '').toLowerCase();
  const key = createHash('sha256').update(normalized, 'utf8').digest('hex');
  return path.join(process.env.LOCALAPPDATA, 'SolDesktopPet', 'installations', key, 'installation.json');
}
