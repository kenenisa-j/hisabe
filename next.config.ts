import type { NextConfig } from "next";
import path from "path";

const nextConfig: NextConfig = {
  outputFileTracingRoot: path.join(__dirname),
  allowedDevOrigins: [
    'localhost:3000',
    '10.5.228.67:3000',
    '10.5.228.67',
    '10.16.206.11:3000',
    '10.16.206.11',
    '10.16.206.144:3000',
    '10.16.206.144',
    '10.16.206.156:3000',
    '10.16.206.156'
  ],
  serverExternalPackages: ['firebase-admin'],
};

export default nextConfig;
