import fs from 'fs';
import sharp from 'sharp';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const svgPath = path.resolve(__dirname, '../../video_downloader_app/assets/icon.svg');
const pngPath = path.resolve(__dirname, '../../video_downloader_app/assets/icon.png');

const svgBuffer = fs.readFileSync(svgPath);

sharp(svgBuffer)
  .resize(1024, 1024)
  .png()
  .toFile(pngPath)
  .then(info => {
    console.log('Successfully generated icon.png:', info);
  })
  .catch(err => {
    console.error('Error generating icon.png:', err);
    process.exit(1);
  });
