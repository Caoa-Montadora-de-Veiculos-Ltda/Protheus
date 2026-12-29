#INCLUDE "TOTVS.CH"
#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"

/*

Execauto para inclusao/alteracao/exclusao dos titulos da Api CAOA - Autoware
@type function
@version 1.0 
@author Eduardo Amaral
@since 23/04/2025

RETORNO OBRIGATORIO

aRet := {}

Contento:
- [1,1] = .T. OU .F.
- [1,2] = LOG POSSITIVO OU NEGATIVO

*/

User Function ZTITAW(oJsonBody,nIDInt,cHeaderID,nOpcao)

    Local cQrySE2
    Local cAliasSE2 := GetNextAlias()
    Local cQrySED
    Local cAliasSED := GetNextAlias()
    Local nI
    Local cCodFor  := ""
    Local cLojaFor := ""
    Local cNomeFor := ""
    
    Local cPrefixo  := GetMV("MV_PREFAW")
    Local cTipoDoc  := ""
    Local cNatAW    := ""
    Local cWFApv    := GetMV("MV_WFAW")

    Local cLog     := ""
    Local aTitulo  := {}
    Local aRet     := {}

	//variaveis de controle log execauto
	Private lMSHelpAuto     := .T.
    Private lAutoErrNoFile  := .T.
    Private lMsErroAuto     := .F.

    //INCLUSAO - OPCAO - 3
    IF nOpcao = 3

        cTipoDoc := IF(oJsonBody["DADOS"]["TIPOSAP"]="EA","NDF",GetMV("MV_TPDOCAW"))     // SE FOR ESTORNO = NDF | SE NAO = PARAMETRO MV_TPDOCAW
    
        DbSelectArea("SA2")
        SA2->(DbSetOrder(3))
        // INDICE - A2_FILIAL+A2_CGC
        SA2->(DbSeek(xFilial("SA2")+oJsonBody["DADOS"]["CNPJFOR"]))

        cCodFor  := SA2->A2_COD
        cLojaFor := SA2->A2_LOJA
        cNomeFor := SA2->A2_NREDUZ

        SA2->(DbCloseArea())

        cQrySED := " SELECT  "		
        cQrySED += " SED.ED_CODIGO AS NATUREZA, "
        cQrySED += " SED.R_E_C_N_O_ AS ZE8RECNO "
        cQrySED += " FROM " + RetSqlName("SED") + " SED "
        cQrySED += " WHERE 1=1 "
        cQrySED += " AND SED.D_E_L_E_T_ = ' ' "
        cQrySED += " AND SED.ED_TIPO = '2' "
        cQrySED += " AND SED.ED_USO = '2' "
        cQrySED += " AND SED.ED_MSBLQL = '2' "
        cQrySED += " AND SED.ED_XTIPO = '"+oJsonBody["DADOS"]["TIPOSAP"]+"' "

        TCQUERY cQrySED NEW ALIAS (cAliasSED)

        If !(cAliasSED)->(EoF())
            cNatAW := (cAliasSED)->NATUREZA
        ELSE
            cNatAW := GetMV("MV_NATAW")
        ENDIF
        
        (cAliasSED)->(DbCloseArea())

        aTitulo := {}
        aAdd(aTitulo, {"E2_FILIAL"  , oJsonBody["DADOS"]["FILIAL"]			    ,Nil})
        aAdd(aTitulo, {"E2_NUM"     , oJsonBody["DADOS"]["NUMERO"]			    ,Nil})
        aAdd(aTitulo, {"E2_PREFIXO" , cPrefixo								    ,Nil})
        aAdd(aTitulo, {"E2_PARCELA" , "01"		                                ,Nil})
        aAdd(aTitulo, {"E2_TIPO"    , cTipoDoc									,Nil})
        aAdd(aTitulo, {"E2_NATUREZ" , cNatAW	                                ,Nil})
        aAdd(aTitulo, {"E2_FORNECE" , cCodFor								    ,Nil})
        aAdd(aTitulo, {"E2_LOJA"    , cLojaFor								    ,Nil})
        aAdd(aTitulo, {"E2_NOMFOR"  , cNomeFor								    ,Nil})
        aAdd(aTitulo, {"E2_EMISSAO" , CtoD(oJsonBody["DADOS"]["EMISSAO"])	    ,Nil})
        aAdd(aTitulo, {"E2_VENCTO"  , CtoD(oJsonBody["DADOS"]["VENCIMENTO"])    ,Nil})
        aAdd(aTitulo, {"E2_VENCREA" , CtoD(oJsonBody["DADOS"]["VENCREAL"])	    ,Nil})
        aAdd(aTitulo, {"E2_VALOR"   , oJsonBody["DADOS"]["VALOR"]			    ,Nil})
        aAdd(aTitulo, {"E2_CONTAD"  , oJsonBody["DADOS"]["CONTACONTABIL"]	    ,Nil})
        aAdd(aTitulo, {"E2_HIST"    , oJsonBody["DADOS"]["HISTORICO"]		    ,Nil})
        aAdd(aTitulo, {"E2_CCUSTO"	, oJsonBody["DADOS"]["CENTROCUSTO"]		    ,NIL})
        aAdd(aTitulo, {"E2_CLVL"	, oJsonBody["DADOS"]["CLASSEVALOR"]		    ,NIL})
        aAdd(aTitulo, {"E2_ITEMCTA",  oJsonBody["DADOS"]["ITEMCONTABIL"]	    ,NIL})
        aAdd(aTitulo, {"E2_MOEDA"   , 1										    ,Nil})
        aAdd(aTitulo, {"E2_XIDAW"   , nIDInt								    ,NIL})
        /* ------------------- CAMPOS ESPECIFICOS CAOA ------------------- */
        aAdd(aTitulo, { "E2_XTPSAP" , oJsonBody["DADOS"]["TIPOSAP"]			    ,NIL})
        aAdd(aTitulo, { "E2_XTNATUR", cNatAW	                                ,NIL})
        aAdd(aTitulo, { "E2_XWFAPV" , cWFApv                    			    ,NIL})
        aAdd(aTitulo, { "E2_XATRIBU", oJsonBody["DADOS"]["ATRIBUICAO"]		    ,NIL})
        aAdd(aTitulo, { "E2_XSISLEG", oJsonBody["DADOS"]["SISTEMAORIGEM"]	    ,NIL})
        aAdd(aTitulo, { "E2_XDTORIG", CtoD(oJsonBody["DADOS"]["DTHRLEGADO"])    ,NIL})
        aAdd(aTitulo, { "E2_XUSRORI", oJsonBody["DADOS"]["USERLEGADO"]		    ,NIL})
        aAdd(aTitulo, { "E2_XCHASSI", oJsonBody["DADOS"]["CHASSI"]			    ,NIL})
        aAdd(aTitulo, { "E2_XPLACA" , oJsonBody["DADOS"]["PLACA"]			    ,NIL})

        Begin Transaction

            MSExecAuto({|x,y| FINA050(x,y)}, aTitulo, 3)

            //Se houve erro, mostra o erro ao usuÃ¡rio e desarma a transaÃ§Ã£o
            If lMsErroAuto

                aLog := GetAutoGRLog()

                //Percorre todas as linhas do log e salva num arquivo txt
                For nI := 1 To Len(aLog)
                    IF ValType(aLog[nI]) == "C"
                        cLog += aLog[nI] + CRLF
                    Endif
                Next nI

                aAdd(aRet, {.F.,cLog})
        
            Else
                
                cLog := "Titulo Inserido com sucesso ID {"+Alltrim(Str(nIDInt,12))+"}."
                
                aAdd(aRet, {.T.,cLog})

            EndIf

        End Transaction

    //ALTERACAO - OPCAO - 4
    ELSEIF nOpcao = 4

        DbSelectArea("SA2")
        SA2->(DbSetOrder(3))
        // INDICE - A2_FILIAL+A2_CGC
        SA2->(DbSeek(xFilial("SA2")+oJsonBody["DADOS"]["CNPJFOR"]))

        cCodFor  := SA2->A2_COD
        cLojaFor := SA2->A2_LOJA
        cNomeFor := SA2->A2_NREDUZ

        SA2->(DbCloseArea())

        cQrySE2 := " SELECT  "
        cQrySE2 += " SE2.E2_FILIAL  AS SE2FILIAL, "
        cQrySE2 += " SE2.E2_PREFIXO AS SE2PREFIXO, "
        cQrySE2 += " SE2.E2_NUM     AS SE2NUM, "
        cQrySE2 += " SE2.E2_PARCELA AS SE2PARCELA, "
        cQrySE2 += " SE2.E2_TIPO    AS SE2TIPO, "				
        cQrySE2 += " SE2.E2_NATUREZ AS SE2NATUREZA, "	
        cQrySE2 += " SE2.E2_XWFAPV  AS SE2WFAPV, "
        cQrySE2 += " SE2.E2_XTPSAP  AS SE2TIPOSAP, "        
        cQrySE2 += " SE2.E2_FORNECE AS SE2FORNECE, "
        cQrySE2 += " SE2.E2_LOJA    AS SE2LOJA "
        cQrySE2 += " FROM " + RetSqlName("SE2") + " SE2 "
        cQrySE2 += " WHERE 1=1 "
        cQrySE2 += " AND SE2.D_E_L_E_T_ = ' ' "
        cQrySE2 += " AND SE2.E2_XIDAW 	= "+cHeaderID+" "

        TCQUERY cQrySE2 NEW ALIAS (cAliasSE2)

        //verifica se o titulo existe
        If !(cAliasSE2)->(EoF())
        
            aTitulo := {}
            aAdd(aTitulo, {"E2_FILIAL"  , (cAliasSE2)->SE2FILIAL      			,Nil})
            aAdd(aTitulo, {"E2_PREFIXO" , (cAliasSE2)->SE2PREFIXO	    		,Nil})
            aAdd(aTitulo, {"E2_NUM"     , (cAliasSE2)->SE2NUM         			,Nil})
            aAdd(aTitulo, {"E2_PARCELA" , (cAliasSE2)->SE2PARCELA    			,Nil})
            aAdd(aTitulo, {"E2_TIPO"    , (cAliasSE2)->SE2TIPO					,Nil})
            aAdd(aTitulo, {"E2_NATUREZ" , (cAliasSE2)->SE2NATUREZA              ,Nil})
            aAdd(aTitulo, {"E2_FORNECE" , cCodFor								,Nil})
            aAdd(aTitulo, {"E2_LOJA"    , cLojaFor								,Nil})
            aAdd(aTitulo, {"E2_NOMFOR"  , cNomeFor								,Nil})
            aAdd(aTitulo, {"E2_EMISSAO" , CtoD(oJsonBody["DADOS"]["EMISSAO"])	,Nil})
            aAdd(aTitulo, {"E2_VENCTO"  , CtoD(oJsonBody["DADOS"]["VENCIMENTO"]),Nil})
            aAdd(aTitulo, {"E2_VENCREA" , CtoD(oJsonBody["DADOS"]["VENCREAL"])	,Nil})
            aAdd(aTitulo, {"E2_VALOR"   , oJsonBody["DADOS"]["VALOR"]			,Nil})
            aAdd(aTitulo, {"E2_CONTAD"  , oJsonBody["DADOS"]["CONTACONTABIL"]	,Nil})
            aAdd(aTitulo, {"E2_HIST"    , oJsonBody["DADOS"]["HISTORICO"]		,Nil})
            aAdd(aTitulo, {"E2_CCUSTO"  , oJsonBody["DADOS"]["CENTROCUSTO"]		,NIL})
            aAdd(aTitulo, {"E2_CLVL"	, oJsonBody["DADOS"]["CLASSEVALOR"]		,NIL})
            aAdd(aTitulo, {"E2_ITEMCTA" , oJsonBody["DADOS"]["ITEMCONTABIL"]	,NIL})
            aAdd(aTitulo, {"E2_MOEDA"   , 1										,Nil})
            aAdd(aTitulo, {"E2_XIDAW"   , Val(cHeaderID)                        ,NIL})
            /* ------------------- CAMPOS ESPECIFICOS CAOA ------------------- */
            aAdd(aTitulo, { "E2_XTPSAP" , (cAliasSE2)->SE2TIPOSAP   			,NIL})
            aAdd(aTitulo, { "E2_XTNATUR", (cAliasSE2)->SE2NATUREZA          	,NIL})
            aAdd(aTitulo, { "E2_XWFAPV" , (cAliasSE2)->SE2WFAPV			        ,NIL})
            aAdd(aTitulo, { "E2_XATRIBU", oJsonBody["DADOS"]["ATRIBUICAO"]		,NIL})
            aAdd(aTitulo, { "E2_XSISLEG", oJsonBody["DADOS"]["SISTEMAORIGEM"]	,NIL})
            aAdd(aTitulo, { "E2_XDTORIG", CtoD(oJsonBody["DADOS"]["DTHRLEGADO"]),NIL})
            aAdd(aTitulo, { "E2_XUSRORI", oJsonBody["DADOS"]["USERLEGADO"]		,NIL})
            aAdd(aTitulo, { "E2_XCHASSI", oJsonBody["DADOS"]["CHASSI"]			,NIL})
            aAdd(aTitulo, { "E2_XPLACA" , oJsonBody["DADOS"]["PLACA"]			,NIL})

            //DbSelectArea("SE2")
            //DbSetOrder(1)
            //// INDICE 1 - E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
            //DbSeek(xFilial("SE2")+(cAliasSE2)->SE2PREFIXO+(cAliasSE2)->SE2NUM+(cAliasSE2)->SE2PARCELA+(cAliasSE2)->SE2TIPO+(cAliasSE2)->SE2FORNECE+(cAliasSE2)->SE2LOJA) //Alteração deve ter o registro SE2 posicionado

            DbSelectArea("SE2")
            //DbSetOrder(18)    // BASE LOCAL - 18
            //DbSetOrder(20)  // BASE CAOA - 20
            SE2->(DbOrderNickName("ID230SE2A")) //E2_FILIAL+E2_XIDAW
            DbSeek(xFilial("SE2")+cHeaderID) // FILIAL + ID INTEGRACAO

            Begin Transaction

                MsExecAuto( { |x,y,z| FINA050(x,y,z)}, aTitulo,, 4)  // 3 - Inclusao, 4 - Alteração, 5 - Exclusão

                //Se houve erro, mostra o erro ao usuÃ¡rio e desarma a transaÃ§Ã£o
                If lMsErroAuto

                    aLog := GetAutoGRLog()

                    //Percorre todas as linhas do log e salva num arquivo txt
                    For nI := 1 To Len(aLog)
                        IF ValType(aLog[nI]) == "C"
                            cLog += aLog[nI] + CRLF
                        Endif
                    Next nI

                    aAdd(aRet, {.F.,cLog})
            
                Else
                    
                    cLog := "Titulo alterado com sucesso ID {"+cHeaderID+"}."
                    
                    aAdd(aRet, {.T.,cLog})

                EndIf

            End Transaction

        ENDIF

        (cAliasSE2)->(DbCloseArea())

    //EXCLUSAO - OPCAO - 5
    ELSEIF nOpcao = 5

        DbSelectArea("SE2")
        //DbSetOrder(18)    // BASE LOCAL - 18
        //DbSetOrder(20)  // BASE CAOA - 20
        SE2->(DbOrderNickName("ID230SE2A")) //E2_FILIAL+E2_XIDAW
        DbSeek(xFilial("SE2")+cHeaderID) // FILIAL + ID INTEGRACAO

        aTitulo := {}
        aAdd(aTitulo, {"E2_PREFIXO", SE2->E2_PREFIXO	,Nil})
        aAdd(aTitulo, {"E2_NUM",     SE2->E2_NUM     	,Nil})
        aAdd(aTitulo, {"E2_PARCELA", SE2->E2_PARCELA    ,Nil})
        aAdd(aTitulo, {"E2_TIPO",    SE2->E2_TIPO		,Nil})
        aAdd(aTitulo, {"E2_NATUREZ", SE2->E2_NATUREZ    ,Nil})
        aAdd(aTitulo, {"E2_FORNECE", SE2->E2_FORNECE	,Nil})
        aAdd(aTitulo, {"E2_LOJA",    SE2->E2_LOJA		,Nil})
        
        Begin Transaction
            
            MsExecAuto( { |x,y,z| FINA050(x,y,z)}, aTitulo,, 5)  // 3 - Inclusao, 4 - Alteração, 5 - Exclusão
            
            //Se houve erro, mostra o erro ao usuario e desarma a transacao
            If lMsErroAuto

                aLog := GetAutoGRLog()

                //Percorre todas as linhas do log e salva num arquivo txt
                For nI := 1 To Len(aLog)
                    IF ValType(aLog[nI]) == "C"
                        cLog += aLog[nI] + CRLF
                    Endif
                Next nI

                aAdd(aRet, {.F.,cLog})
        
            Else
                
                cLog := "Titulo deletado com sucesso ID {"+cHeaderID+"}."
                
                aAdd(aRet, {.T.,cLog})

            EndIf

        End Transaction

    ENDIF

Return aRet
