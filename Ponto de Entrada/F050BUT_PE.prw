#Include 'Totvs.ch'
#Include 'FWMVCDEF.ch'

/*/{Protheus.doc} F050BUT
    O ponto de entrada permite incluir botões customizados nos processos 
    de inclusão, alteração, visualização e exclusão da rotina Contas a Pagar.
@author HUB-TOTVS
@since 04/04/2025
@Return aRotina array com novos botoes
/*/
USER FUNCTION F050BUT()

    Local aButton := {}

    aAdd(aButton,{'S4WB011N',{ || EVSLIB():getfor()},'Consulta Fornecedor'}) //01
    aAdd(aButton,{'S4WB011N',{ || EVSLIB():getDadosNotaFiscal()},'Consulta Nota Fiscal'})//02
    aAdd(aButton,{'S4WB011N',{ || EVSLIB():getDanfe(1)},'Consulta Danfe'})//2.1
    aAdd(aButton,{'S4WB011N',{ || EVSLIB():getDanfe(2)},'Consulta XML'})//2.1
    aAdd(aButton,{'S4WB011N',{ || EVSLIB():getPedidocompra()},'Consulta Pedido de Compra'})//03
    aAdd(aButton,{'S4WB011N',{ || EVSLIB():getContabil()},'Consulta Contabil'})//04
    //aAdd(aButton,{'S4WB011N',{ || EVSLIB():getAprovTitulo()},'Consulta Aprovação do Titulo'})//05
    aAdd(aButton,{'S4WB011N',{ || EVSLIB():getCentroCusto()},'Consulta Centro de Custo'})//06
    aAdd(aButton,{'S4WB011N',{ || EVSLIB():getDadosBancarios()},'Consulta Dados Bancários'})//08
    aAdd(aButton,{'S4WB011N',{ || EVSLIB():getSolicitacaocompra()},'Consulta Solicitação de Compra'})//13
    If U_F0233910() //PCCRFO - 17/12/2025 - Chamado 339
        aAdd(aButton,{'S4WB011N',{ || U_F0233910('FINA665')},'Consulta Cadastro de Viagem'})    
        aAdd(aButton,{'S4WB011N',{ || U_F0233910('FINA667')},'Consulta Adiantamento de Viagem'})
    EndIf
    If U_F0261910() //PCCRFO - 26/02/2026 - Chamado 619
        aAdd(aButton,{'S4WB011N',{ || U_F0261910('FINA677')},'Consulta Prestacao de Contas'})
    EndIf
      
Return(aButton)
