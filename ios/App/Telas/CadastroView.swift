import AnilhaCore
import SwiftUI

/// O aceite dos termos do site (src/screens/Consent.tsx), com o mesmo texto: aparece antes de
/// tudo, uma vez por versão. Dados de saúde não são pedidos aqui; ficam em Você > Privacidade.
struct ConsentimentoView: View {
    let conta: ContaStore
    let pedirSaida: () -> Void
    @State private var aceito = false
    @State private var apagando = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tema.Espaco.e5) {
                CabecalhoAnilha(titulo: "Seus dados no Anilha", selo: "Antes de começar", icone: "lock.shield").entradaAnilha(0)
                VStack(alignment: .leading, spacing: Tema.Espaco.e4) {
                    Text("Seus treinos são seus. Ficam no seu aparelho e em servidores no Brasil.").font(.headline)
                    Text(atualizou ? "Atualizamos os termos de uso e a política de privacidade. Leia o resumo e confirme para continuar."
                                   : "Antes de começar, veja o que o app guarda e por quê.")
                        .foregroundStyle(Tema.tintaSuave)
                    VStack(alignment: .leading, spacing: Tema.Espaco.e3) {
                        item("Seu e-mail, para você entrar com um código, sem senha.")
                        item("Treinos, corridas e plano, para montar e ajustar a sua semana.")
                        item("Dados de saúde, como peso e dores, só se você permitir depois, em Você. Até lá, essas funções ficam desligadas.")
                        item("Nada é vendido nem usado para publicidade. O app não usa cookies.")
                        item("Você baixa ou apaga tudo quando quiser, em Você.")
                    }
                    Link("Política de privacidade", destination: Site.url("/privacidade/")).frame(minHeight: 44)
                    Link("Termos de uso", destination: Site.url("/termos/")).frame(minHeight: 44)
                    Toggle("Tenho 18 anos ou mais e aceito os Termos de uso e a Política de privacidade", isOn: $aceito)
                        .accessibilityIdentifier("cadastro-aceite")
                    if let erro = conta.erro { Text(erro).foregroundStyle(Tema.perigo) }
                    Button { Task { _ = await conta.aceitarTermos() } } label: {
                        Text(conta.ocupado ? "Salvando" : "Continuar").frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.principalAnilha).controlSize(.large)
                    .disabled(!aceito || conta.ocupado)
                    .accessibilityIdentifier("cadastro-continuar")
                }
                .padding(Tema.Espaco.e5).cartao(raio: Tema.Raio.xxl).entradaAnilha(1)
                HStack {
                    Button("Sair", systemImage: "rectangle.portrait.and.arrow.right") { pedirSaida() }
                    Spacer()
                    Button("Apagar conta", systemImage: "trash", role: .destructive) { apagando = true }
                }
                .frame(minHeight: 44)
            }
            .padding(Tema.Espaco.e5)
        }
        .background { FundoAnilha() }
        .navigationTitle("Seus dados").navigationBarTitleDisplayMode(.inline)
        // O mesmo apagar de Você: só com "APAGAR" digitado e com internet.
        .sheet(isPresented: $apagando) { ApagarConta(conta: conta) }
    }
    /// Já aceitou uma versão anterior: o texto diz que os termos mudaram.
    private var atualizou: Bool {
        guard let termos = conta.consentimento?.fields["termos"] else { return false }
        return termos != .null
    }
    private func item(_ texto: String) -> some View {
        Label { Text(texto) } icon: { Image(systemName: "checkmark.circle").foregroundStyle(Tema.marca) }
    }
}

/// Primeiro acesso pelo iPhone: as perguntas de treino e o primeiro plano, como o /comecar do
/// site. O perfil nasce aqui, igual ao EnsureProfile do site, para o plano ter onde gravar.
struct CadastroView: View {
    let conta: ContaStore
    let today: String
    let pedirSaida: () -> Void

    var body: some View {
        PlanoNovoView(conta: conta, today: today, cadastro: true)
            .onAppear { conta.criarPerfilSeFaltar() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Sair", systemImage: "rectangle.portrait.and.arrow.right") { pedirSaida() }
                }
            }
    }
}
