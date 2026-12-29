#Include "PROTHEUS.CH"
//--------------------------------------------------------------
/*/{Protheus.doc} CAOEIC02
Description

@param xParam Parameter Description
@return xRet Return Description
@author  -
@since 21/04/2025
/*/
//--------------------------------------------------------------
User Function CAOEIC02()
    Local _cCond
    Local cCond := SWA->WA_CPAGTO
    Local _nValor
    Local nValor := TRB->WB_FOBMOE
    Local oCancelar
    Local oSalvar
    Local oSay1
    Local oSay2
    Static oDlg

    DEFINE MSDIALOG oDlg TITLE "Alteracao de Valor" FROM 000, 000  TO 260, 500 COLORS 0, 16777215 PIXEL

    @ 050, 067 SAY oSay1 PROMPT "Cond. Pagto"                       SIZE 032, 010 OF oDlg COLORS 0, 16777215 PIXEL
    @ 072, 067 SAY oSay2 PROMPT "Valor Parc"                        SIZE 032, 010 OF oDlg COLORS 0, 16777215 PIXEL
    @ 050, 107 MSGET _cCond  VAR cCond                              SIZE 042, 010 OF oDlg F3 "SE4" COLORS 0, 16777215 PIXEL
    @ 072, 107 MSGET _nValor VAR nValor PICTURE '@e 999,999,999.99' SIZE 075, 010 OF oDlg COLORS 0, 16777215 PIXEL
    @ 100, 080 BUTTON oSalvar   PROMPT "Atualizar"                  SIZE 035, 014 OF oDlg PIXEL ACTION(CAOEIC2A(cCond,nValor),oDlg:End())
    @ 100, 130 BUTTON oCancelar PROMPT "Cancelar"                   SIZE 035, 014 OF oDlg PIXEL ACTION(oDlg:End())

    @ 011, 022 MSPANEL oPanel1 PROMPT "Ajuste de valores - Controle de Câmbio" SIZE 205, 020 OF oDlg COLORS 0, 16777215 CENTERED RAISED


    ACTIVATE MSDIALOG oDlg CENTERED

Return


/*/{Protheus.doc} CAOEIC2A
description Rotina para efetuar a verificação da condição de pagto e alterar as parcelas do financeiro - Contas à Pagar
@type function
@version
@author Luciano Garcia
@since 4/21/2025
@return variant, return_description
/*/
Static Function CAOEIC2A(cCond,nValor)

    //--Verificação da cond de pagto
    EW4->(DbSetORder(2)) //--EW4_FILIAL+EW4_HAWB+EW4_INVOIC+EW4_FORN+EW4_FORLOJ
    if !Empty(cCond)
        SE4->(dbsetorder(1))
        if SE4->(!msseek(xFilial("SE4")+cCond))
            fwAlertError("Condição de Pagamento não encontrada", "CAOEIC2A")
            return
        endif
    endif

    //--Verifica se a condição de pagamento escolhida é diferente da condição atual
    IF SWA->WA_CPAGTO <> cCond

    Endif
    SWB->(DbSetOrder(1)) //--WB_FILIAL+WB_HAWB+WB_PO_DI+WB_INVOICE+WB_FORN+WB_LOJA+WB_LINHA
    IF SWB->(MsSeek(TRB->WB_FILORI+TRB->WB_HAWB+TRB->WB_PO_DI+TRB->WB_INVOICE+TRB->WB_FORN+TRB->WB_LOJA+TRB->WB_LINHA))
        //--Avalia se o Valor é para maior ou menor e efetua a alteração e gravação do log
        SE2->(DbSetOrder(1)) //-- E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
        IF SE2->(MsSeek(avkey(Subs(SWB->WB_FILIAL,1,4),"E2_FILIAL")+SWB->WB_PREFIXO+SWB->WB_NUMDUP+SWB->WB_PARCELA+SWB->WB_TIPOTIT+SWB->WB_FORN+SWB->WB_LOJA))
            //--Caso a alteração for maior
            IF nValor > SE2->E2_VALOR
                IF Empty(SE2->E2_BAIXA)
                    Reclock("SE2",.F.)
                    SE2->E2_VALOR   := nValor
                    SE2->E2_SALDO   := nValor
                    SE2->E2_VLCRUZ  := nValor
                    SE2->E2_BASEPIS := nValor
                    SE2->E2_BASECSL := nValor
                    SE2->E2_BASEISS := nValor
                    SE2->E2_BASEIRF := nValor
                    SE2->E2_BASEINS := nValor
                    SE2->(MsUnlock())
                Endif
                Reclock("TRB",.F.)
                TRB->WB_FOBMOE := nValor
                MsUnlock()
                Reclock("SWB",.F.)
                SWB->WB_FOBMOE := nValor
                SWB->WB_VLIQ  := nValor
                MsUnlock() 
                IF EW4->(MsSeek(SWB->WB_FILIAL+TRB->WB_HAWB+TRB->WB_INVOICE+TRB->WB_FORN+TRB->WB_LOJA))
                    if (nValor - EW4->EW4_TOTINV) > 0
                        Reclock("EW4",.F.)
                        EW4->EW4_FOBTOT := (nValor - EW4->EW4_FRETEI)
                        EW4->EW4_TOTINV := nValor
                        MsUnlock()
                    else
  
                    Endif
                Endif

                FWAlertSuccess("Parcela alterada com sucesso", "CAOEIC02")
                oDlg:End()
            Endif
        Endif
    Endif
return
