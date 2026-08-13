const fs = require('node:fs/promises');
const fsSync = require('node:fs');
const path = require('node:path');

function loadSharp() {
  try {
    return require('sharp');
  } catch (localError) {
    const temporaryNodeModules = process.env.PATH.split(path.delimiter)
      .map((entry) => path.dirname(entry))
      .find((entry) => fsSync.existsSync(path.join(entry, 'sharp', 'package.json')));
    if (temporaryNodeModules) {
      return require(path.join(temporaryNodeModules, 'sharp'));
    }
    throw localError;
  }
}

const sharp = loadSharp();

const root = path.resolve(__dirname, '..');
const masterLogoPath = path.join(root, 'assets', 'branding', 'comabem_logo.svg');

const regularTargets = [
  ['assets/branding/comabem_logo.png', 1024],
  ['web/favicon.png', 64],
  ['web/icons/Icon-192.png', 192],
  ['web/icons/Icon-512.png', 512],
  ['android/app/src/main/res/mipmap-mdpi/ic_launcher.png', 48],
  ['android/app/src/main/res/mipmap-hdpi/ic_launcher.png', 72],
  ['android/app/src/main/res/mipmap-xhdpi/ic_launcher.png', 96],
  ['android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png', 144],
  ['android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png', 192],
];

const maskableTargets = [
  ['web/icons/Icon-maskable-192.png', 192],
  ['web/icons/Icon-maskable-512.png', 512],
];

async function writePng(relativePath, image, size) {
  const destination = path.join(root, relativePath);
  await fs.mkdir(path.dirname(destination), { recursive: true });
  await image.png().toFile(destination);

  const metadata = await sharp(destination).metadata();
  if (metadata.width !== size || metadata.height !== size) {
    throw new Error(
      `Invalid dimensions for ${relativePath}: ${metadata.width}x${metadata.height}; expected ${size}x${size}`,
    );
  }
  console.log(`Generated and validated ${relativePath} (${size}x${size})`);
}

async function main() {
  const masterLogo = await fs.readFile(masterLogoPath);

  for (const [relativePath, size] of regularTargets) {
    await writePng(relativePath, sharp(masterLogo).resize(size, size), size);
  }

  for (const [relativePath, size] of maskableTargets) {
    const logoSize = Math.round(size * 0.78);
    const logo = await sharp(masterLogo).resize(logoSize, logoSize).png().toBuffer();
    const maskableIcon = sharp({
      create: {
        width: size,
        height: size,
        channels: 4,
        background: '#F8F7EB',
      },
    }).composite([{ input: logo, gravity: 'centre' }]);
    await writePng(relativePath, maskableIcon, size);
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
