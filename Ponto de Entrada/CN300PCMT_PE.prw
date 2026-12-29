#include "TOTVS.ch"
#include "FWMVCDEF.ch"

//------------------------------------------------------------------
/*/{Protheus.doc} CN300PCMT
Ponto de entrada pre-commit do CNTA300.
Chamado via ExecBlock("CN300PCMT") imediatamente antes do
FWFormCommit, dentro da transacao, antes da gravacao fisica.

Uso atual:
  ID60 - MIT041: Estrategia de alcada na revisao de contratos.
  Chama U_F0106010 apenas em operacao de INSERT com CN9_TIPREV
  preenchido (revisao). Inclusao de novo contrato e exclusao
  nao entram na customizacao.

  Ordem de execucao (NAO INVERTER):
  1. U_F0106010 (ID60) - zera CN9_APROV no model para bloquear a
     geracao de SCR. Roda ANTES da trilha, portanto a trilha registra
     a saida do conteudo. O retorno do conteudo, feito por RecLock no
     F010601B (MODELCOMMITNTTS), e registrado pela propria rotina
     atraves de U_F0120716.
     Invertendo a ordem, a saida do conteudo deixaria de ser
     registrada e restaria apenas o retorno, sem par correspondente.
  2. U_F0120701 - trilha de auditoria de campos (SZH).
     Chamada UNICA. Nao acrescentar uma segunda chamada apos o
     F010601B: cada execucao refaz a comparacao completa e duplicaria
     todas as ocorrencias, nao apenas as de CN9_APROV.

@author     Wanderley M Silva / Edson Bella
@since      06/05/2026
@version    1.3
@type       User function
@history    04/08/2026 - Saulo Colpa - MIT031 ID207
            Atualizacao do comentario de ordem de execucao e troca da
            chamada U_F0140501 por U_F0120701. Sem alteracao de logica.
/*/
//------------------------------------------------------------------
User Function CN300PCMT()
    Local aParam := PARAMIXB
    Local oModel := NIL
    Local lRet   := .T.

    If ValType(aParam) == "A" .And. Len(aParam) >= 1
        oModel := aParam[1]
    EndIf

    // ID60 - Executa apenas em INSERT (revisao com CN9_TIPREV preenchido)
    // Inclusao de novo contrato e exclusao nao devem acionar a logica de alcada
    // Deve rodar ANTES da trilha - ver comentario de ordem no cabecalho
    If ValType(oModel) == "O" .And. oModel:GetOperation() == MODEL_OPERATION_INSERT
        If FindFunction("U_F0106010")
            lRet := U_F0106010(oModel)
        EndIf
    EndIf

    // Trilha de auditoria de campos (SZH) - roda apos ID60
    If FindFunction("U_F0120701")
        U_F0120701()
    EndIf

Return lRet
