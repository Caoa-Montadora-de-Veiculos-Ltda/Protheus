#Include "TOTVS.ch"

/*/{Protheus.doc} F0100110
Função gatilho para validar a data de vencimento não permitindo que a quantidade de dias seja inferior ao informada no parâmetros FS_GP00101
Este fonte se encontra na validação do campo E2_VENCTO
- Comando E2_VENCTO - Iif(Existblock("F0100110"),Execblock("F0100110"),.T.)
- Chamado no FA290TOK_PE.prw    (Removido)
- Chamado no F565TOK_PE.prw     (Removido)
- Chamado no MT100TOK_PE.prw    (Removido)
@type user function
@author Denis Rodrigues
@since 31/07/2026
@history 09/09/2026 ,Plinio Ribeiro ,Ajustes MIT031: 
                    1.Inclusão manual de títulos no Contas a Pagar pelo Protheus (FINA050|FINA750)
                    2.Títulos gerados automaticamente a partir da inclusão de Documentos de Entrada (MATA103)
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example (examples)
@see (links_or_references)
/*/
User Function F0100110()

    Local cFunName  As Character
    Local cPermUser As Character
    Local cMsg1     As Character
    Local cMsg2     As Character
    Local dDtaEmis  As Date
    Local nMinDias  As Numeric
    Local lOK       As Logical

    cFunName    := AllTrim(FunName())
    cPermUser   := AllTrim(SuperGetMV("FS_C010012",.F.,""))//Indica os usuarios não passarao pela validação

    If !(lOk := IsBlind() .Or. !(cFunName $ "FINA050|FINA750|MATA103") .Or. __CUSERID $ cPermUser)
        
        nMinDias := SuperGetMV("FS_N010011",.F.,5)//Parametro contendo os dias uteis
        dDtaEmis := IIf(cFunName=="MATA103",M->DDEMISSAO,M->E2_EMISSAO)

        If !(lOk := nMinDias < DateWorkDay(dDtaEmis,M->E2_VENCTO,.F.,.F.,.F.))
            cMsg1 := "O Vencimento do Titulo deve ser igual ou superior a <b>" + cValToChar(nMinDias) + " dias uteis.</b>"
            cMsg2 := "Informe outra data de vencimento."
            Help(NIL,NIL,"FS_GP00101",NIL,cMsg1,1,0,NIL,NIL,NIL,NIL,NIL,{cMsg2} )
        EndIf 
    
    EndIf 

Return( lOK )
