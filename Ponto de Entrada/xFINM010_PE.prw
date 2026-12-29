#include "Protheus.ch"

/*/{Protheus.doc} FINM010
Ponto de entrada na baixa do contas a receber
@type userfunction
@Claudio Guidi 
@since 01/07/2025
@version 12.1.2410
@history 17/12/2026; Wanderley M Silva; Chamado 001078 - INCNCC nao inclui a NCC que ja existe (o FORMPOS do FK1 roda de novo na gravacao de juros/desconto) e, sem interface, registra o erro no console em vez de Alert/MostraErro, que derrubavam o job do retorno CNAB.
@history 22/12/2026; Joni; Chamado 001091 (GAP017, cenario 583) - Baixa em Massa/Lote CAOA (F0143201): a NCC com Razao
         Especial A tambem e gerada quando o motivo do lote nao movimenta banco (o padrao grava FK1_TPDOC = BA e nao VL).
         A baixa manual e o retorno CNAB seguem como estavam.
/*/
User Function FINM010()
Local aParam := PARAMIXB
Local lRet := .T.
Local oSubModel := ''
Local cIdPonto := ''
Local cIdModel := ''
Local lLote := FwIsInCallStack("U_F0143201") //Chamado 001091

If aParam <> NIL
    oSubModel := aParam[1] //Objeto do formulário ou do modelo, conforme o caso
    cIdPonto  := aParam[2] //ID do local de execução do ponto de entrada
    cIdModel  := aParam[3] //ID do formulário
    If cIdPonto == 'FORMPOS' // Na validação total do formulário.
        If cIdModel == 'FK1DETAIL' //Validação do formulário FK1
            If "VL" $ oSubModel:GetValue("FK1_TPDOC") .Or. (lLote .And. AllTrim(oSubModel:GetValue("FK1_TPDOC")) $ "BA|V2") //Condição para alteração de gravação
                //CHAMADO 000397 - AJUSTADO REGRA PARA GERACAO DO NCC APENAS PARA RAZAO 'F'
                //IF AllTrim(SE1->E1_XCONPAG) == 'A' .AND. AllTrim(SE1->E1_XCODRAZ) == 'F' .AND. !Empty(AllTrim(SE1->E1_NUMBCO))  
                IF AllTrim(SE1->E1_XCODRAZ) == 'F' 

                    //Chamado 001091 - na baixa em lote, a NCC/RA da aba propria nao gera outra NCC
                    If !lLote .Or. !(AllTrim(SE1->E1_TIPO) $ "NCC|RA")
                        INCNCC(lLote)
                    EndIf
                ENDIF
            EndIF
        EndIf
    EndIf
EndIf

Return lRet

//inclusão do NCC na baixa 
Static Function INCNCC(lLote)
Local aArea    := FwGetArea()
Local aAreaSE1 := SE1->(FwGetArea())
Local lJob     := IsBlind()  // Chamado 001078
Local cChvNCC  := ""         // Chamado 001078
Local aErroAut := {}         // Chamado 001078
Local cErro    := ""         // Chamado 001078
Local nX       := 0          // Chamado 001078
Local cTitulo  := ""         // Chamado 001078

Private lMsHelpAuto := lLote // Chamado 001091 - no lote a mensagem vai para o log, sem janela							
Private lMsErroAuto := .F.
// Chamado 001078 - sem interface o log do ExecAuto fica em memoria (GetAutoGRLog), sem MostraErro
Private lAutoErrNoFile := lJob .Or. lLote // Chamado 001091 - no lote o erro volta para o log da rotina

// Chamado 001078 - na baixa com juros/desconto o padrao revalida a linha do FK1 (FINXBX, valores acessorios)
// e este PE roda de novo: se a NCC do titulo ja existe, nao inclui outra
cChvNCC := SE1->E1_FILIAL + SE1->E1_PREFIXO + SE1->E1_NUM + SE1->E1_PARCELA + PadR("NCC", GetSX3Cache("E1_TIPO", "X3_TAMANHO"))
cTitulo := AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA)
SE1->(DbSetOrder(1))
If SE1->(MsSeek(cChvNCC))
    If lLote .And. Empty(_cF432Inf) //Chamado 001091 - vazio: a NCC nao foi gerada nesta mesma baixa
        _cF432Inf := "Já existe NCC para o título " + cTitulo + " (Razão Especial F): não foi gerada outra." + CRLF
    EndIf
    SE1->(FWRestArea(aAreaSE1))
    FWRestArea(aArea)
    Return
EndIf
SE1->(FWRestArea(aAreaSE1))

aVetor := { {"E1_PREFIXO" , SE1->E1_PREFIXO , Nil},;
            {"E1_NUM"     , SE1->E1_NUM     , Nil},;
            {"E1_PARCELA" , SE1->E1_PARCELA , Nil},;
            {"E1_TIPO"    , "NCC"           , Nil},;
            {"E1_FILIAL"  , SE1->E1_FILIAL  , Nil},;
            {"E1_XNUMATR"  ,SE1->E1_XNUMATR  , Nil},;
            {"E1_XREFER"   ,SE1->E1_XREFER  , Nil},;
            {"E1_XFORMA "  ,SE1->E1_XFORMA  , Nil},;
            {"E1_NATUREZ" , SE1->E1_NATUREZ , Nil},;
            {"E1_CLIENTE" , SE1->E1_CLIENTE , Nil},;
            {"E1_LOJA"    , SE1->E1_LOJA    , Nil},;
            {"E1_EMISSAO" , SE1->E1_EMISSAO , Nil},;
            {"E1_VENCTO"  , SE1->E1_VENCTO  , Nil},;
            {"E1_XEMP"    , SE1->E1_XEMP    , Nil},;
            {"E1_XDIVIS"  , SE1->E1_XDIVIS  , Nil},;
            {"E1_XFIL"    , SE1->E1_XFIL    , Nil},;
            {"E1_XTPSAP"  , SE1->E1_XTPSAP  , Nil},;
            {"E1_XCHASSI" , SE1->E1_XCHASSI , Nil},;
            {"E1_XCODRAZ" , "A"             , Nil},;
            {"E1_VALOR"   , SE1->E1_VALOR   , Nil} }

//Chamado 001091 - baixa em lote: a NCC leva o lote no historico (o cancelamento do lote exclui so ela)
If lLote
    aAdd(aVetor, {"E1_HIST", "BX LOTE: " + AllTrim(_cF432Lot), Nil})
EndIf

MSExecAuto({|x, y| FINA040(x, y)}, aVetor, 3)

//Chamado 001091 - no lote o erro volta para a rotina, que desfaz o lote inteiro
If lLote
    If lMsErroAuto
        _cF432NCC := "Erro ao incluir a NCC (Razão Especial A) do título " + cTitulo + ":" + CRLF
        aEval(GetAutoGRLog(), {|x| _cF432NCC += x + CRLF})
    Else
        _cF432Inf := "NCC gerada com Razão Especial A para o título " + cTitulo + "." + CRLF
    EndIf
ElseIf lMsErroAuto
    // Chamado 001078 - em job (FINA205) Alert/MostraErro derrubam a thread (JOB threads doesn't support remote/visual components)
    If lJob
        aErroAut := GetAutoGRLog()
        For nX := 1 To Len(aErroAut)
            cErro += AllTrim(aErroAut[nX]) + " "
        Next nX
        Conout("[FINM010 > NCC] Erro ao incluir NCC do título " + cTitulo + ": " + cErro)
    Else
        Alert("Erro ao incluir NCC")
        MostraErro()
    EndIf
Endif

SE1->(FWRestArea(aAreaSE1))
FWRestArea(aArea)
Return
