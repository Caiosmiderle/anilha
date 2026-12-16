import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { TERMS_VERSION } from '../consent';

describe('termos no iPhone', () => {
  it('o cadastro nativo grava a mesma versão dos termos que o site pede', () => {
    const swift = readFileSync('ios/App/Servicos/ContaStore.swift', 'utf8');
    expect(swift).toContain(`static let versaoTermos = "${TERMS_VERSION}"`);
  });

  it('o aceite do iPhone repete o resumo do site, sem texto jurídico novo', () => {
    const site = readFileSync('src/screens/Consent.tsx', 'utf8');
    const swift = readFileSync('ios/App/Telas/CadastroView.swift', 'utf8');
    for (const line of [
      'Seu e-mail, para você entrar com um código, sem senha.',
      'Treinos, corridas e plano, para montar e ajustar a sua semana.',
      'Nada é vendido nem usado para publicidade. O app não usa cookies.',
      'Você baixa ou apaga tudo quando quiser, em Você.',
      'Tenho 18 anos ou mais e aceito os Termos de uso e a Política de privacidade',
    ]) {
      expect(site).toContain(line);
      expect(swift).toContain(line);
    }
  });
});
