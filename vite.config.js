import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// GitHub Pages serves this repository at /dayline/ rather than the domain root.
export default defineConfig({
  plugins: [react()],
  base: '/dayline/',
});
