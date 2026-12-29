#Include "TOTVS.ch"

/*/{Protheus.doc} A103CND2
Este ponto de entrada é utilizado para alterar a condição de pagamento na nota fiscal de entrada.
Rotina: MATA103X.prx
@type 	User function
@author Plinio Ribeiro  
@since 	09/09/2026
@params PARAMIXB    ,Array  ,{Data Vencto,Valor da parcela}
@return aParams     ,Array  ,{Data Vencto,Valor da parcela}
/*/
User Function A103CND2()

    Local aParams   As Array
    Local cMsgErr   As Character
    Local cMsgSol   As Character
    Local dDatVen   As Date
    Local nMinimo   As Numeric
    Local nValTot   As Numeric
    Local nI        As Numeric

    aParams := PARAMIXB

    If !IsBlind() .And. FWIsInCallStack("MATA103") .And. !(__CUSERID $ AllTrim(SuperGetMV("FS_C010012",.F.,""))) //Indica os usuarios não passarao pela validação - Chamado 863 - Odair Junior

        nMinimo := SuperGetMV("FS_N010011",.F.,5)
        dDatVen := DataValida(M->DDEMISSAO + nMinimo)

        While DateWorkDay(M->DDEMISSAO,dDatVen,.F.,.F.,.F.) <= nMinimo
            dDatVen += 1
        End

        For nI := 1 To Len(PARAMIXB)
        
            If PARAMIXB[nI][1] < dDatVen

                cMsgErr := "O Vencimento do Titulo deve ser igual ou superior a <b>" + cValToChar(nMinimo) + " dias uteis.</b>"
                cMsgSol := "Informe outra Condição de Pagamento."
                Help(NIL,NIL,"FS_GP00101",NIL,cMsgErr,1,0,NIL,NIL,NIL,NIL,NIL,{cMsgSol} )

                cCondicao   := Space(GetSX3Cache("E4_CODIGO","X3_TAMANHO"))
                cCondicaoOLD:= ""
                Eval(bRefresh)

                nValTot := 0
                aEval(PARAMIXB,{|x| nValTot += x[2] } )

                aParams := {{dDatVen, nValTot}}

                Exit

            EndIf

        Next

    EndIf

Return aParams
