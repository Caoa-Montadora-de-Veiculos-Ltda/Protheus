#Include "TOTVS.ch"

/*/{Protheus.doc} F0157301
Função de visualização da alçada. Cópia da função A120Posic do fonte MATXALC.PRX. Usada apenas para IM e SC com alçada contábil.

@author	Rafael Riego
@since	11/02/2026
@param  cAlias, character, alias do arquivo
@param  nReg, numeric, numero do registro
@param  nOpcx, numeric, opcao selecionada
@param  cTipoDoc, character, tipo do Documento
@param  lStatus, logical, informa se salva status
@param  lResid, logical, se visualiza resíduo
/*/
User Function F0157301(cAlias,nReg,nOpcx,cTipoDoc,lStatus,lResid)

    Local aArea			:= GetArea()
    Local aSavCols		:= {}
    Local aSavHead		:= {}
    Local cHelpApv		:= OemToAnsi("Este documento nao possui controle de aprovacao ou deve ser aprovado pelo controle de alçadas.") // "Este documento nao possui controle de aprovacao ou deve ser aprovado pelo controle de alçadas."
    Local cAliasSCR		:= GetNextAlias()
    Local cComprador	:= ""
    Local cSituaca  	:= ""
    Local cNumDoc		:= ""
    Local cStatus		:= "Documento aprovado" // "Documento aprovado"
    Local cTitle		:= ""
    Local cTitDoc		:= ""
    Local cAddHeader	:= ""
    Local cAprovador	:= ""
    Local nSavN			:= 0
    Local nX   			:= 0
    Local oDlg			:= NIL
    Local oGet			:= NIL
    Local oBold			:= NIL
    Local lExAprov		:= SuperGetMV("MV_EXAPROV",.F.,.F.)
    Local lAprPCEC		:= SuperGetMV("MV_APRPCEC",.F.,.F.)
    Local lAprSAEC		:= SuperGetMV("MV_APRSAEC",.F.,.F.)
    Local lAprSCEC		:= SuperGetMV("MV_APRSCEC",.F.,.F.)
    Local lAprCTEC		:= SuperGetMV("MV_APRCTEC",.F.,0) <> 0
    Local lAprMDEC		:= SuperGetMV("MV_APRMDEC",.F.,0) <> 0
    Local cAprIPPC		:= SuperGetMv("MV_APRIPPC",.F.,'2')
    Local lCtCorp		:= .F.
    Local lMdCorp		:= .F.
    Local cQuery   		:= ""
    Local aStruSCR 		:= SCR->(dbStruct())
    Local cFilSCR 		:= ""
    Local cFilDBM		:= ""
    Local lFluig		:= SuperGetMV("MV_APWFECM",.F.,"1") == "1" .And. !Empty(AllTrim(GetNewPar("MV_ECMURL",""))) .And. FWWFFluig()
    Local nTotal 		:= 0
    Local aCposPe 		:= {}
    Local nP 			:= 0
    Local lRegraItem    := .F.

    DEFAULT cTipoDoc := "PC"
    DEFAULT lStatus  := .T.
    DEFAULT lResid   := .F.
    DEFAULT nOpcx    := 2

    cFilSCR     := IIf(cTipoDoc $ 'IC|CT|IR|RV',CnFilCtr(CN9->CN9_NUMERO),xFilial("SCR"))
    cFilDBM     := xFilial("DBM")
    //Id 537 - Regra customizada para obter a observação por item (DBM) e não por alçada única (SCR)
    
    If (lRegraItem  := (cTipoDoc == "SC" .And. SuperGetMv("MV_APRSCEC", .F., .F.)) .Or. cTipoDoc == "IM")
        cStatus := ""
    EndIf

    If lStatus
        aSavCols := aClone(aCols)
        aSavHead := aClone(aHeader)
        nSavN := N
    Else
        Private aCols := {}
        Private aHeader := {}
        Private N := 1
    EndIf

    dbSelectArea(cAlias)
    MsGoto(nReg)

    IF cTipoDoc $ "PC|AE|IP"
        If !Empty(SC7->C7_APROV) .Or. cTipoDoc == "IP"
            cTitle  	:= OemToAnsi("Aprovacao do Pedido de Compra") // "Aprovacao do Pedido de Compra"
            cTitDoc 	:= OemToAnsi("Pedido") // "Pedido"
            cHelpApv	:= OemToAnsi("Este pedido nao possui controle de aprovacao.") // "Este pedido nao possui controle de aprovacao."
            cNumDoc 	:= SC7->C7_NUM
            cComprador	:= UsrRetName(SC7->C7_USER)
        EndIf
    ElseIf cTipoDoc == "CP"
        If !Empty(SC3->C3_APROV)
            cTitle 		:= OemToAnsi("Aprovacao do Contrato de Parceria") // "Aprovacao do Contrato de Parceria"
            cTitDoc 	:= OemToAnsi("Contrato") // "Contrato"
            cHelpApv	:= OemToAnsi("Este Contrato nao possui controle de aprovacao.") // "Este Contrato nao possui controle de aprovacao."
            cNumDoc		:= SC3->C3_NUM
            cComprador	:= UsrRetName(SC3->C3_USER)
        EndIf
    ElseIf cTipoDoc == "NF"
        If !Empty(SF1->F1_APROV)
            cTitle		:= OemToAnsi("Aprovacao da Nota Fiscal de Entrada") // "Aprovacao da Nota Fiscal de Entrada"
            cTitDoc		:= OemToAnsi("Nota Fiscal") // "Nota Fiscal"
            cHelpApv	:= OemToAnsi("Esta Nota Fiscal nao possui controle de aprovacao.") // "Esta Nota Fiscal nao possui controle de aprovacao."
            cNumDoc		:= SF1->F1_DOC+SF1->F1_SERIE+SF1->F1_FORNECE+SF1->F1_LOJA
        EndIf
    ElseIf cTipoDoc $ "MD|IM"
        cTitle   	:= OemToAnsi("Aprovação da  Medição de Contrato")//"Aprovação da  Medição de Contrato"
        cTitDoc   	:= OemToAnsi("Medição")//"Medição"
        cHelpApv  	:= OemToAnsi("Esta medição não possui controle de aprovação")//"Esta medição não possui controle de aprovação"
        cAprovador	:= OemToAnsi("Aprovadores")//"Aprovadores"
        lMdCorp	:= Empty(CND->CND_FILIAL)
        cNumDoc   	:= CND->CND_NUMMED
        cComprador	:= CND->CND_APROV + " - " + Posicione("SAL",1,xFilial("SAL")+CND->CND_APROV, "AL_DESC")
    ElseIf cTipoDoc $ "CT|IC"
        cTitle    	:= OemToAnsi("Aprovação de Contrato")//"Aprovação de Contrato"
        cTitDoc   	:= OemToAnsi("Contratos")//"Contratos"
        cHelpApv  	:= OemToAnsi("Este contrato não possui controle de aprovação")//"Este contrato não possui controle de aprovação"
        cAprovador	:= OemToAnsi("Aprovadores")//"Aprovadores"
        lCtCorp	:= Empty(CN9->CN9_FILIAL)
        cNumDoc   	:= CN9->CN9_NUMERO + " - " + CN9->CN9_REVISA
        cComprador	:= CN9->CN9_APROV + " - " + Posicione("SAL",1,xFilial("SAL")+CN9->CN9_APROV, "AL_DESC")
    ElseIf cTipoDoc == "SC"
        cTitle   	:= OemToAnsi("Aprovacao da Solicitação de Compra") // "Aprovacao da Solicitação de Compra"
        cTitDoc  	:= OemToAnsi("Solicitação") // "Solicitação"
        cHelpApv  	:= OemToAnsi("Esta solicitação nao possui controle de aprovacao.") // "Esta solicitação nao possui controle de aprovacao."
        cNumDoc   	:= SC1->C1_NUM
        cComprador	:= UsrRetName(SC1->C1_USER)
    ElseIf cTipoDoc == "SA"
        cTitle    	:= OemToAnsi("Aprovação da Solicitação de Armazém") // "Aprovação da Solicitação de Armazém"
        cTitDoc   	:= OemToAnsi("Solicitação") // "Solicitação"
        cHelpApv  	:= OemToAnsi("Esta solicitação nao possui controle de aprovação.") // "Esta solicitação nao possui controle de aprovação."
        cNumDoc   	:= SCP->CP_NUM
        cComprador  := SCP->CP_SOLICIT
    ElseIf cTipoDoc $ "RV|IR"
        cTitle		:= OemToAnsi("Aprovação de Contrato")//"Aprovação de Contrato"
        cTitDoc   	:= OemToAnsi("Contrato")//"Contrato"
        cHelpApv  	:= OemToAnsi("Este contrato não possui controle de aprovação")//"Este contrato não possui controle de aprovação"
        cAprovador	:= OemToAnsi("Aprovadores")//"Aprovadores"
        lCtCorp	:= Empty(CN9->CN9_FILIAL)
        cNumDoc   	:= CN9->CN9_NUMERO + " - " + CN9->CN9_REVISA
        cComprador	:= CN9->CN9_APROV + " - " + Posicione("SAL",1,xFilial("SAL")+CN9->CN9_APROV, "AL_DESC")
    ElseIf cTipoDoc $ "PV|DV"
        cTitle  	:= OemToAnsi("Aprovação do Pedido de Venda") // "Aprovação do Pedido de Venda"
        cTitDoc 	:= OemToAnsi("Pedido") // "Pedido"
        cHelpApv	:= OemToAnsi("Este pedido não possui controle de aprovacao.") // "Este pedido não possui controle de aprovacao."
        cAprovador	:= OemToAnsi("Aprovadores") // "Aprovadores"
        cNumDoc 	:= SC5->C5_NUM
    EndIf

    If !Empty(cNumDoc)
        aHeader:= {}
        aCols  := {}

        //ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
        //³ Ponto de Entrada para adicionar Campos SCR na MsGetDados     ³
        //ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
        If ExistBlock("A120PSCR")
            cAddHeader := ExecBlock("A120PSCR", .F., .F. )
            aCposPe := StrTokArr2(cAddHeader,"/",.F.) //Tratamento para adcionar campos na query
            If ValType(cAddHeader) <> "C"
                cAddHeader := ""
            Endif
        Endif

        //ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
        //³ Faz a montagem do aHeader com os campos fixos.               ³
        //ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
        SX3->(dbSetOrder(1))
        SX3->(MsSeek("SCR"))
        If (cTipoDoc $ "PC|IP" .And. lAprPCEC) .Or.;
                (cTipoDoc == "SA" .And. lAprSAEC) .Or.;
                (cTipoDoc == "SC" .And. lAprSCEC) .Or.;
                (cTipoDoc $ "CT|IC" .And. lAprCTEC) .Or.;
                (cTipoDoc $ "MD|IM" .And. lAprMDEC) .Or.;
                (cTipoDoc $ "SC|IP|PC" .and. MtExistDBM(cTipoDoc,cNumDoc))
            AADD(aHeader,{"Item","bCR_ITEM","",8,0,"","","C","",""} )	// Item
        Endif

        While !SX3->(EOF()) .And. (SX3->X3_ARQUIVO == "SCR")
            IF AllTrim(SX3->X3_CAMPO)$"CR_NIVEL/CR_OBS/CR_DATALIB/CR_TIPO/CR_ITGRP" + Iif(lFluig,"/CR_FLUIG","") + cAddHeader
                AADD(aHeader,{	TRIM(X3Titulo()),;
                                SX3->X3_CAMPO,;
                                SX3->X3_PICTURE,;
                                SX3->X3_TAMANHO,;
                                SX3->X3_DECIMAL,;
                                SX3->X3_VALID,;
                                SX3->X3_USADO,;
                                SX3->X3_TIPO,;
                                SX3->X3_ARQUIVO,;
                                SX3->X3_CONTEXT } )

                If AllTrim(SX3->X3_CAMPO) == "CR_NIVEL"
                    AADD(aHeader,{ OemToAnsi("Aprovador Responsável"),"bCR_NOME",   "",15,0,"","","C","",""} )	//"Aprovador Responsável"
                    AADD(aHeader,{ OemToAnsi("Situação"),"bCR_SITUACA","",20,0,"","","C","",""} )	//"Situação"
                    AADD(aHeader,{ OemToAnsi("Avaliado por"),"bCR_NOMELIB","",15,0,"","","C","",""} )	//"Avaliado por"
                EndIf

                If AllTrim(SX3->X3_CAMPO) == "CR_DATALIB"
                    AADD(aHeader,{ OemToAnsi("Grupo"),"bCR_GRUPO","",6,0,"","","C","",""} )	//"Grupo"
                EndIf

            Endif

            SX3->(dbSkip())
        EndDo

        ADHeadRec("SCR",aHeader)

        //Caso seja alterado a Query para não apresentar todos os campos da SCR (SELECT SCR.*), avalie o P.E A120PSCR, e adicione a tratativa igual a do PC e IP
        //para adicionar os campos trazidos através do P.E.
        If cTipoDoc == "PC"

            cQuery    := "SELECT "
            cQuery    += "COALESCE(
            cQuery    += "(SELECT DISTINCT C7_NUM FROM " +RetSqlName("SC7")"
            cQuery    += " WHERE C7_FILIAL = '" + fwxFilial('SC7') + "'
            cQuery    += " AND C7_NUM = '"+Padr(SC7->C7_NUM,Len(SCR->CR_NUM)) + "' AND C7_RESIDUO = 'S'), ' ' ) C7_RESIDUO, "
            cQuery    += "   SCR.CR_USER, "
            cQuery    += "   SCR.CR_TIPO, "
            cQuery    += "   SCR.CR_GRUPO, "
            cQuery    += "   SCR.CR_STATUS, "
            cQuery    += "   SCR.CR_USERLIB, "
            cQuery    += "   SCR.CR_NIVEL, "
            cQuery    += "   SCR.CR_DATALIB, "
            cQuery    += "   SCR.CR_FLUIG, "
            If Len(aCposPe) > 0
                For nP := 1 To Len(aCposPe)
                    cQuery += "SCR." + aCposPe[nP] + ","
                Next nP
            EndIf
            cQuery    += "   SCR.R_E_C_N_O_ SCRRECNO, "
            cQuery    += "   SCR.CR_OBS "
            cQuery    += "FROM "+RetSqlName("SCR")+" SCR "
            cQuery    += "WHERE SCR.CR_FILIAL='"+cFilSCR+"' AND "
            cQuery    += "SCR.CR_NUM = '"+Padr(SC7->C7_NUM,Len(SCR->CR_NUM)) + "'"

            If cAprIPPC == "1"//Verificação do parâmetro MV_APRIPPC para mostrar no log de aprovação (IP+PC)
                cQuery    += " AND SCR.CR_TIPO IN ('PC','IP') "
            Else
                cQuery    += " AND SCR.CR_TIPO = 'PC' "
            EndIf
            cQuery    += " AND SCR.D_E_L_E_T_=' ' "

        ElseIf cTipoDoc == "AE"
            cQuery    := "SELECT SCR.*,SCR.R_E_C_N_O_ SCRRECNO FROM "+RetSqlName("SCR")+" SCR "
            cQuery    += "WHERE SCR.CR_FILIAL='"+cFilSCR+"' AND "
            cQuery    += "SCR.CR_NUM = '"+Padr(SC7->C7_NUM,Len(SCR->CR_NUM))+"' AND "
            cQuery    += "SCR.CR_TIPO = 'AE' "
            If lExAprov .And. lResid
                cQuery    += " "
            Else
                cQuery    += "AND SCR.D_E_L_E_T_=' ' "
            EndIf
        ElseIf cTipoDoc == "CP"
            cQuery    := "SELECT SCR.*,SCR.R_E_C_N_O_ SCRRECNO FROM "+RetSqlName("SCR")+" SCR "
            cQuery    += "WHERE SCR.CR_FILIAL='"+cFilSCR+"' AND "
            cQuery    += "SCR.CR_NUM = '"+Padr(SC3->C3_NUM,Len(SCR->CR_NUM))+"' AND "
            cQuery    += "SCR.CR_TIPO = 'CP' "
            If !lExAprov .Or. SC3->C3_RESIDUO != "S"
                cQuery    += "AND SCR.D_E_L_E_T_=' ' "
            EndIf
        ElseIf cTipoDoc == "NF"
            cQuery    := "SELECT SCR.*,SCR.R_E_C_N_O_ SCRRECNO FROM "+RetSqlName("SCR")+" SCR "
            cQuery    += "WHERE SCR.CR_FILIAL='"+cFilSCR+"' AND "
            cQuery    += "SCR.CR_NUM = '"+Padr(SF1->F1_DOC+SF1->F1_SERIE+SF1->F1_FORNECE+SF1->F1_LOJA,Len(SCR->CR_NUM))+"' AND "
            cQuery    += "SCR.CR_TIPO = 'NF' "
            cQuery    += "AND SCR.D_E_L_E_T_=' ' "
        ElseIf cTipoDoc == "MD"
            cQuery    := "SELECT SCR.*,SCR.R_E_C_N_O_ SCRRECNO FROM "+RetSqlName("SCR")+" SCR "
            cQuery    += "WHERE "
            If !lMdCorp
                cQuery		+= "SCR.CR_FILIAL='"+cFilSCR+"' AND "
            EndIf
            cQuery    += "SCR.CR_NUM = '"+Padr(CND->CND_NUMMED,Len(SCR->CR_NUM))+"' AND "
            cQuery    += "SCR.CR_TIPO = 'MD' "
            cQuery    += "AND SCR.D_E_L_E_T_=' ' "
        ElseIf cTipoDoc == "SC"
            cAliasSCR  := GetNextAlias()
            cQuery     := "SELECT SCR.*,DBM.DBM_ITEM,DBM.DBM_ITEMRA,DBM.DBM_APROV,SCR.R_E_C_N_O_ SCRRECNO "
            cQuery     += ", DBM.R_E_C_N_O_ DBMRECNO, DBM.DBM_XSTATU"
            cQuery	   += "FROM "+RetSqlName("SCR")+" SCR LEFT JOIN "
            cQuery	   += RetSqlName("DBM")+" DBM ON "
            cQuery	   += "SCR.CR_TIPO=DBM.DBM_TIPO AND "
            cQuery	   += "SCR.CR_NUM=DBM.DBM_NUM AND "
            cQuery	   += "SCR.CR_GRUPO=DBM.DBM_GRUPO AND "
            cQuery	   += "SCR.CR_ITGRP=DBM.DBM_ITGRP AND "
            If MtVerTipcom(SC1->C1_NUM,cTipoDoc)
                cQuery	   += "SCR.CR_TIPCOM = DBM.DBM_TIPCOM AND "
            Endif
            cQuery	   += "SCR.CR_USER=DBM.DBM_USER AND "
            cQuery	   += "SCR.CR_USERORI=DBM.DBM_USEROR AND "
            cQuery	   += "SCR.CR_APROV=DBM.DBM_USAPRO AND "
            cQuery	   += "SCR.CR_APRORI=DBM.DBM_USAPOR AND "
            cQuery	   += "SCR.D_E_L_E_T_ = DBM.D_E_L_E_T_ "
            cQuery     += "WHERE SCR.CR_FILIAL='"+cFilSCR+"' AND "
            cQuery     += "DBM.DBM_FILIAL='"+cFilDBM+"' AND "
            cQuery     += "SCR.CR_NUM = '"+Padr(SC1->C1_NUM,Len(SCR->CR_NUM))+"' AND "
            cQuery     += "SCR.CR_TIPO = 'SC' "

            If (lExAprov .AND. !lResid) .OR. !lExAprov
                cQuery    += "AND SCR.D_E_L_E_T_=' ' "
            Else
                //Realiza Filtro dos Deletados Apenas para os Registros Sem C1_RESIDUO = 'S'
                cQrySC1 := "JOIN " + RetSqlName("SC1") + " SC1 "
                cQrySC1 += "	ON SC1.C1_NUM = SCR.CR_NUM "
                cQrySC1 += "	AND SC1.C1_ITEM = DBM.DBM_ITEM "
                cQrySC1 += "	AND SC1.D_E_L_E_T_ = ' ' "
                cQrySC1 += "	AND (CASE WHEN SC1.C1_RESIDUO = ' ' THEN SCR.D_E_L_E_T_ ELSE ' ' END) = ' ' "
                cQuery := StrTran(cQuery,"WHERE",cQrySC1+"WHERE")

                //Adiciona coluna C1_RESIDUO
                cQuery := StrTran(cQuery,"SCR.*","SC1.C1_RESIDUO,SCR.*")

                //Apresenta somente o último registro da SCR distinto para cada item (não lista registros desnecessários)
                cQuery	  += "AND SCR.R_E_C_N_O_ IN (SELECT DISTINCT MAX(SCR_.R_E_C_N_O_) "
                cQuery    += "FROM "+RetSqlName("SCR") + " SCR_ LEFT JOIN "
                cQuery	   += RetSqlName("DBM")+" DBM_ ON "
                cQuery	   += "SCR_.CR_TIPO=DBM_.DBM_TIPO AND "
                cQuery	   += "SCR_.CR_NUM=DBM_.DBM_NUM AND "
                cQuery	   += "SCR_.CR_GRUPO=DBM_.DBM_GRUPO AND "
                cQuery	   += "SCR_.CR_ITGRP=DBM_.DBM_ITGRP AND "
                cQuery	   += "SCR_.CR_USER=DBM_.DBM_USER AND "
                cQuery	   += "SCR_.CR_USERORI=DBM_.DBM_USEROR AND "
                cQuery	   += "SCR_.CR_APROV=DBM_.DBM_USAPRO AND "
                cQuery	   += "SCR_.CR_APRORI=DBM_.DBM_USAPOR AND "
                cQuery	   += "SCR_.D_E_L_E_T_ = DBM_.D_E_L_E_T_ "
                cQuery    += "GROUP BY CR_NUM, CR_USER, CR_APROV, CR_ITGRP, CR_DATALIB, CR_USERLIB, CR_LIBAPRO, CR_GRUPO, DBM_.DBM_ITEM)"
            EndIf
        ElseIf cTipoDoc == "SA"
            cQuery    := "SELECT SCR.*,DBM.DBM_ITEM,DBM.DBM_ITEMRA,SCR.R_E_C_N_O_ SCRRECNO "
            cQuery	   += "FROM "+RetSqlName("SCR")+" SCR LEFT JOIN "
            cQuery	   += RetSqlName("DBM")+" DBM ON "
            cQuery	   += "CR_TIPO=DBM_TIPO AND "
            cQuery	   += "CR_NUM=DBM_NUM AND "
            cQuery	   += "CR_GRUPO=DBM_GRUPO AND "
            cQuery	   += "CR_ITGRP=DBM_ITGRP AND "
            cQuery	   += "CR_USER=DBM_USER AND "
            cQuery	   += "CR_USERORI=DBM_USEROR AND "
            cQuery	   += "CR_APROV=DBM_USAPRO AND "
            cQuery	   += "CR_APRORI=DBM_USAPOR "
            cQuery    += "WHERE SCR.CR_FILIAL='"+cFilSCR+"' AND "
            cQuery    += "SCR.CR_NUM = '"+Padr(SCP->CP_NUM,Len(SCR->CR_NUM))+"' AND "
            cQuery    += "SCR.CR_TIPO = 'SA' "
            If !lExAprov
                cQuery    += "AND DBM.D_E_L_E_T_=' ' "
                cQuery    += "AND SCR.D_E_L_E_T_=' ' "
            EndIf
        ElseIf cTipoDoc == "IP"
            cQuery  := "SELECT "
            If (lExAprov .AND. lResid)
                cQuery    += "DISTINCT DBM_ITEM,"
            endif
            cQuery    += " CR_FILIAL, CR_TIPO, CR_NUM, CR_NIVEL,CR_USER,CR_GRUPO,CR_STATUS,CR_USERLIB,' 'XC7_RESIDUO,"
            cQuery	  += " CR_DATALIB, CR_ITGRP, DBM.DBM_ITEM,DBM.DBM_APROV,DBM.DBM_ITEMRA,SCR.R_E_C_N_O_ SCRRECNO "

            If Len(aCposPe) > 0
                For nP := 1 To Len(aCposPe)
                    cQuery += "," + aCposPe[nP]
                Next nP
            EndIf

            cQuery	  += "FROM "+RetSqlName("SCR")+" SCR LEFT JOIN "
            cQuery	  += RetSqlName("DBM")+" DBM ON "
            cQuery    += "	 DBM.DBM_FILIAL='"+cFilDBM+"' AND "
            cQuery	  += "	 SCR.CR_TIPO=DBM.DBM_TIPO AND "
            cQuery	  += "	 SCR.CR_NUM=DBM.DBM_NUM AND "
            cQuery	  += "	 SCR.CR_GRUPO=DBM.DBM_GRUPO AND "
            cQuery	  += "	 SCR.CR_ITGRP=DBM.DBM_ITGRP AND "
            If MtVerTipcom(SC7->C7_NUM,cTipoDoc)
                cQuery	  += "	 SCR.CR_TIPCOM =DBM.DBM_TIPCOM AND "
            Endif
            cQuery	  += "	 SCR.CR_USER=DBM.DBM_USER AND "
            cQuery	  += "	 SCR.CR_USERORI=DBM.DBM_USEROR AND "
            cQuery	  += "	 SCR.CR_APROV=DBM.DBM_USAPRO AND "
            cQuery	  += "	 SCR.CR_APRORI=DBM.DBM_USAPOR "

            If (lExAprov .AND. !lResid) .OR. !lExAprov
                cQuery	  += " AND SCR.D_E_L_E_T_ = DBM.D_E_L_E_T_ "
                cQuery	  += " AND DBM.D_E_L_E_T_ = ' ' "
            Endif
            cQuery    += " WHERE SCR.CR_FILIAL='"+cFilSCR+"' AND "
            cQuery    += " SCR.CR_NUM = '"+Padr(SC7->C7_NUM,Len(SCR->CR_NUM))+"' AND "
            cQuery    += " SCR.CR_TIPO IN('IP','PC')"
            If (lExAprov .AND. !lResid) .OR. !lExAprov
                cQuery    += " AND SCR.D_E_L_E_T_=' ' "
            Else
                //Realiza Filtro dos Deletados Apenas para os Registros Sem C1_RESIDUO = 'S'
                cQrySC7 := " LEFT JOIN " + RetSqlName("SC7") + " SC7 "
                cQrySC7 += "	ON SC7.C7_NUM = SCR.CR_NUM "
                cQrySC7 += "	AND SC7.C7_ITEM = DBM.DBM_ITEM "
                cQrySC7 += "	AND SC7.D_E_L_E_T_ = ' ' "
                cQrySC7 += "	AND (CASE WHEN SC7.C7_RESIDUO = ' ' THEN SCR.D_E_L_E_T_ ELSE ' ' END) = ' ' "
                cQuery := StrTran(cQuery,"WHERE",cQrySC7+"WHERE")

                //Adiciona coluna C7_RESIDUO
                cQuery := StrTran(cQuery,"' 'XC7_RESIDUO,","SC7.C7_RESIDUO,")

                //Apresenta somente o último registro da SCR distinto para cada item (não lista registros desnecessários)
                cQuery	  += "AND SCR.R_E_C_N_O_ IN (SELECT DISTINCT MAX(SCR_.R_E_C_N_O_) "
                cQuery    += "FROM "+RetSqlName("SCR") + " SCR_ LEFT JOIN "
                cQuery	   += RetSqlName("DBM")+" DBM_ ON "
                cQuery	   += "SCR_.CR_TIPO=DBM_.DBM_TIPO AND "
                cQuery	   += "SCR_.CR_NUM=DBM_.DBM_NUM AND "
                cQuery	   += "SCR_.CR_GRUPO=DBM_.DBM_GRUPO AND "
                cQuery	   += "SCR_.CR_ITGRP=DBM_.DBM_ITGRP AND "
                cQuery	   += "SCR_.CR_USER=DBM_.DBM_USER AND "
                cQuery	   += "SCR_.CR_USERORI=DBM_.DBM_USEROR AND "
                cQuery	   += "SCR_.CR_APROV=DBM_.DBM_USAPRO AND "
                cQuery	   += "SCR_.CR_APRORI=DBM_.DBM_USAPOR "
                If (lExAprov .AND. !lResid) .OR. !lExAprov
                    cQuery	   += " AND SCR_.D_E_L_E_T_ = DBM_.D_E_L_E_T_ "
                Endif
                cQuery	   += "AND SCR_.CR_FILIAL  = SCR.CR_FILIAL "
                cQuery	   += "AND SCR_.CR_NUM =   SCR.CR_NUM "

                cQuery    += "GROUP BY CR_NUM, CR_USER, CR_APROV, CR_ITGRP, CR_DATALIB, CR_USERLIB, CR_LIBAPRO, CR_GRUPO)"
            EndIf
        ElseIf cTipoDoc == "CT"
            cQuery    := "SELECT SCR.*,SCR.R_E_C_N_O_ SCRRECNO FROM "+RetSqlName("SCR")+" SCR "
            cQuery    += "WHERE "
            If !lCtCorp
                cQuery		+= "SCR.CR_FILIAL='"+cFilSCR+"' AND "
            EndIf
            cQuery    += "SCR.CR_NUM = '"+Padr(CN9->CN9_NUMERO+CN9->CN9_REVISA,Len(SCR->CR_NUM))+"' AND "
            cQuery    += "SCR.CR_TIPO IN ('CT','RV') "
            cQuery    += "AND SCR.D_E_L_E_T_=' ' "
        ElseIf cTipoDoc == "IC"
            cQuery    := "SELECT SCR.*,DBM.DBM_ITEM,DBM.DBM_ITEMRA,SCR.R_E_C_N_O_ SCRRECNO "
            cQuery	   += "FROM "+RetSqlName("SCR")+" SCR LEFT JOIN "
            cQuery	   += RetSqlName("DBM")+" DBM ON "
            cQuery	   += "CR_TIPO=DBM_TIPO AND "
            cQuery	   += "CR_NUM=DBM_NUM AND "
            cQuery	   += "CR_GRUPO=DBM_GRUPO AND "
            cQuery	   += "CR_ITGRP=DBM_ITGRP AND "
            cQuery	   += "CR_USER=DBM_USER AND "
            cQuery	   += "CR_USERORI=DBM_USEROR AND "
            cQuery	   += "CR_APROV=DBM_USAPRO AND "
            cQuery	   += "CR_APRORI=DBM_USAPOR AND "
            cQuery    += "DBM.D_E_L_E_T_= ' ' "
            cQuery    += "WHERE "
            If !lCtCorp
                cQuery		+= "SCR.CR_FILIAL='"+cFilSCR+"' AND "
            EndIf
            cQuery    += "SCR.CR_NUM LIKE '"+CN9->CN9_NUMERO+CN9->CN9_REVISA+"%' AND "
            cQuery    += "(SCR.CR_TIPO = 'IC' OR SCR.CR_TIPO = 'CT' )"
            cQuery    += "AND SCR.D_E_L_E_T_=' ' "
        ElseIf cTipoDoc == "IM"
            cQuery     := "SELECT SCR.*,DBM.DBM_ITEM,DBM.DBM_ITEMRA,SCR.R_E_C_N_O_ SCRRECNO "
            cQuery     += ", DBM.R_E_C_N_O_ DBMRECNO, DBM.DBM_XSTATU"
            cQuery	   += "FROM "+RetSqlName("SCR")+" SCR LEFT JOIN "
            cQuery	   += RetSqlName("DBM")+" DBM ON "
            cQuery	   += "CR_TIPO=DBM_TIPO AND "
            cQuery	   += "CR_NUM=DBM_NUM AND "
            cQuery	   += "CR_GRUPO=DBM_GRUPO AND "
            cQuery	   += "CR_ITGRP=DBM_ITGRP AND "
            cQuery	   += "CR_USER=DBM_USER AND "
            cQuery	   += "CR_USERORI=DBM_USEROR AND "
            cQuery	   += "CR_APROV=DBM_USAPRO AND "
            cQuery	   += "CR_APRORI=DBM_USAPOR AND "
            cQuery     += "DBM.D_E_L_E_T_= ' ' "
            cQuery     += "WHERE "
            If !lMdCorp
                cQuery		+= "SCR.CR_FILIAL='"+cFilSCR+"' AND "
            EndIf
            cQuery    += "SCR.CR_NUM LIKE '"+CND->CND_NUMMED+"%' AND "
            cQuery    += "(SCR.CR_TIPO = 'IM' OR SCR.CR_TIPO = 'MD' )"
            cQuery    += "AND SCR.D_E_L_E_T_=' ' "
        ElseIf cTipoDoc == "IR"
            cQuery    := "SELECT SCR.*,DBM.DBM_ITEM,DBM.DBM_ITEMRA,SCR.R_E_C_N_O_ SCRRECNO "
            cQuery	   += "FROM "+RetSqlName("SCR")+" SCR LEFT JOIN "
            cQuery	   += RetSqlName("DBM")+" DBM ON "
            cQuery	   += "CR_TIPO=DBM_TIPO AND "
            cQuery	   += "CR_NUM=DBM_NUM AND "
            cQuery	   += "CR_GRUPO=DBM_GRUPO AND "
            cQuery	   += "CR_ITGRP=DBM_ITGRP AND "
            cQuery	   += "CR_USER=DBM_USER AND "
            cQuery	   += "CR_USERORI=DBM_USEROR AND "
            cQuery	   += "CR_APROV=DBM_USAPRO AND "
            cQuery	   += "CR_APRORI=DBM_USAPOR AND "
            cQuery    += "DBM.D_E_L_E_T_= ' ' "
            cQuery    += "WHERE "
            If !lCtCorp
                cQuery		+= "SCR.CR_FILIAL='"+xFilial("SCR")+"' AND "
            EndIf
            cQuery    += "SCR.CR_NUM LIKE '"+CN9->CN9_NUMERO+CN9->CN9_REVISA+"%' AND "
            cQuery    += "(SCR.CR_TIPO = 'IR' OR SCR.CR_TIPO = 'RV' )"
            cQuery    += "AND SCR.D_E_L_E_T_=' ' "
        ElseIf cTipoDoc $ "PV|DV"
            cQuery    := "SELECT SCR.CR_FILIAL, SCR.CR_NUM, SCR.CR_TIPO, SCR.CR_USER, SCR.CR_APROV, "
            cQuery    += "SCR.CR_NIVEL, SCR.CR_STATUS, SCR.CR_DATALIB, SCR.CR_TOTAL, SCR.CR_EMISSAO, "
            cQuery    += "SCR.CR_USERLIB, SCR.CR_OBS, SCR.CR_LIBAPRO, SCR.CR_VALLIB, SCR.CR_TIPOLIM, "
            cQuery    += "SCR.CR_WF, SCR.CR_MOEDA, SCR.CR_TXMOEDA, SCR.CR_USERORI, SCR.CR_APRORI, "
            cQuery    += "SCR.CR_GRUPO, SCR.CR_ITGRP, SCR.CR_FLUIG, SCR.CR_PRAZO, SCR.CR_AVISO, "
            cQuery    += "SCR.CR_ULTAVIS, SCR.CR_ESCALON, SCR.CR_ESCALSP, SCR.CR_NFMOTBL, SCR.CR_NFMOBLQ, "
            cQuery    += "SCR.CR_TIPCOM, SCR.D_E_L_E_T_, SCR.R_E_C_N_O_ SCRRECNO "
            cQuery    += "FROM "+RetSqlName("SCR")+" SCR "
            cQuery    += "WHERE "
            cQuery	  += "SCR.CR_FILIAL='"+FwxFilial("SCR")+"' AND "
            cQuery    += "SCR.CR_NUM = '"+Alltrim(SC5->C5_NUM)+"' AND "
            cQuery    += "SCR.CR_TIPO IN ('PV','DV') "
            cQuery    += "AND SCR.D_E_L_E_T_=' ' "
        EndIf
        cQuery += "ORDER BY "+SqlOrder(SCR->(IndexKey()))
        cQuery := ChangeQuery(cQuery)
        dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasSCR)

        //Verifica se for pedido de compra e se parâmetro MV_EXAPROV para mostrar histórico de SRC deletada está ativo.
        //Caso não encontre registros ativos (SCR recriada quando eliminado resíduo de PC atendido parcialmente)
        //procura os registros de histórico deletado (pq SCR é deletada e não é recriada se pedido não foi atendido parcialmente)
        If cTipoDoc == "PC" .AND. !((lExAprov .AND. !lResid) .OR. !lExAprov)
            Count To nTotal
            If nTotal == 0

                (cAliasSCR)->(DbCloseArea())
                cQuery := StrTran(cQuery,"SCR.D_E_L_E_T_=' '","SCR.D_E_L_E_T_='*'")

                dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasSCR)
            Else
                (cAliasSCR)->(DbGoTop())
            EndIf
        EndIf

        For nX := 1 To Len(aStruSCR)
            If aStruSCR[nX][2]<>"C"
                TcSetField(cAliasSCR,aStruSCR[nX][1],aStruSCR[nX][2],aStruSCR[nX][3],aStruSCR[nX][4])
            EndIf
        Next nX

        While !(cAliasSCR)->(Eof())
            aAdd(aCols,Array(Len(aHeader)+1))

            For nX := 1 to Len(aHeader)
                If IsHeadRec(aHeader[nX][2])
                    aTail(aCols)[nX] := (cAliasSCR)->SCRRECNO
                ElseIf IsHeadAlias(aHeader[nX][2])
                    aTail(aCols)[nX] := "SCR"
                ElseIf aHeader[nX][02] == "bCR_NOME"
                    aTail(aCols)[nX] := UsrRetName((cAliasSCR)->CR_USER)
                ElseIf aHeader[nX][02] == "bCR_ITEM"
                    If lAprPCEC .Or. lAprSAEC .Or. lAprSCEC .Or. lAprCTEC .Or. lAprMDEC
                        If (cAliasSCR)->CR_TIPO $ "SC|SA|IP|IC|IM"
                            aTail(aCols)[nX] := AllTrim((cAliasSCR)->DBM_ITEM) + IIF(!Empty((cAliasSCR)->DBM_ITEMRA),"-"+(cAliasSCR)->DBM_ITEMRA,"")
                        Else
                            aTail(aCols)[nX] := Replicate("-",8)
                        Endif
                    Endif
                ElseIf aHeader[nX][02] == "bCR_GRUPO"
                    aTail(aCols)[nX] := (cAliasSCR)->CR_GRUPO
                ElseIf aHeader[nX][02] == "bCR_SITUACA"
                    If lRegraItem
                        cSituaca    := X3COMBO("DBM_XSTATU", (cAliasSCR)->DBM_XSTATU)

                        //executa uma vez só
                        If Empty(cStatus)
                            cStatus := RetStatus(AllTrim((cAliasSCR)->CR_NUM), cTipoDoc)
                        EndIf

                        If cTipoDoc == "SC" .AND. !((lExAprov .AND. !lResid) .OR. !lExAprov)
                            If (cAliasSCR)->(FieldPos("C1_RESIDUO")) > 0 .AND. !Empty((cAliasSCR)->C1_RESIDUO)
                                If !("Elim.Resíduo/" $ cStatus)
                                    cStatus	:= "Elim.Resíduo/" + cStatus //"Elim.Resíduo/" + Status
                                Endif
                                cSituaca 	:= "Elim.Resíduo/" + cSituaca //"Elim.Resíduo/" + Situação
                            EndIf
                        EndIf
                    Else
                        Do Case
                            Case ((cAliasSCR)->CR_TIPO = "SC" .OR. (cAliasSCR)->CR_TIPO = "IP") .And. (cAliasSCR)->CR_STATUS == "01" .And. (cAliasSCR)->DBM_APROV == "1"
                                cSituaca := OemToAnsi("Aprovado") //"Aprovado"
                            Case (cAliasSCR)->CR_STATUS == "01"
                                cSituaca := OemToAnsi("Pendente em níveis anteriores") //"Pendente em níveis anteriores"
                                If cStatus == "Documento aprovado" //"Documento aprovado"
                                    cStatus := "Aguardando liberação(ões)" //"Aguardando liberação(ões)"
                                EndIf
                            Case ((cAliasSCR)->CR_TIPO = "SC" .OR. (cAliasSCR)->CR_TIPO = "IP") .And. (cAliasSCR)->CR_STATUS == "02" .And. (cAliasSCR)->DBM_APROV == "1"
                                cSituaca := OemToAnsi("Aprovado") //"Aprovado"
                            Case (cAliasSCR)->CR_STATUS == "02"
                                cSituaca := OemToAnsi("Pendente") //"Pendente"
                                If cStatus == "Documento aprovado" //"Documento aprovado"
                                    cStatus := "Aguardando liberação(ões)" //"Aguardando liberação(ões)"
                                EndIf
                            Case (cAliasSCR)->CR_STATUS == "03"
                                cSituaca := OemToAnsi("Aprovado") //"Aprovado"
                            Case (cAliasSCR)->CR_STATUS == "04"
                                cSituaca := OemToAnsi("Bloqueado") //"Bloqueado"
                                If cStatus # "Documento aprovado" //"Documento aprovado"
                                    cStatus := "Documento bloqueado" //"Documento bloqueado"
                                EndIf
                            Case (cAliasSCR)->CR_STATUS == "05"
                                cSituaca := OemToAnsi("Aprovado/rejeitado pelo nível") //"Aprovado/rejeitado pelo nível"
                            Case (cAliasSCR)->CR_STATUS == "06"
                                cSituaca := "Rejeitado"	//"Rejeitado"
                                If cStatus # "Documento rejeitado" //"Documento rejeitado"
                                    cStatus := "Documento rejeitado" //"Documento rejeitado"
                                EndIf
                            Case (cAliasSCR)->CR_STATUS == "07"
                                cSituaca := "Rejeitado/bloqueado por outro usuário"	//"Rejeitado/bloqueado por outro usuário"
                                If cStatus # "Documento rejeitado" //"Documento rejeitado"
                                    cStatus := "Documento rejeitado"//"Documento rejeitado"
                                EndIf
                        EndCase

                        If cTipoDoc == "SC" .AND. !((lExAprov .AND. !lResid) .OR. !lExAprov)
                            If (cAliasSCR)->(FieldPos("C1_RESIDUO"))>0 .AND. !Empty((cAliasSCR)->C1_RESIDUO)
                                If !("Elim.Resíduo/" $ cStatus)
                                    cStatus	:= "Elim.Resíduo/" + cStatus //"Elim.Resíduo/" + Status
                                Endif
                                cSituaca 	:= "Elim.Resíduo/" + cSituaca //"Elim.Resíduo/" + Situação
                            EndIf
                        ElseIf cTipoDoc $ "IP|PC" .AND. (cAliasSCR)->(FieldPos("C7_RESIDUO"))>0 .AND. !Empty((cAliasSCR)->C7_RESIDUO)
                            If !("Elim.Resíduo/" $ cStatus)
                                cStatus	:= "Elim.Resíduo/" + cStatus //"Elim.Resíduo/" + Status
                            Endif
                            cSituaca 	:= "Elim.Resíduo/" + cSituaca //"Elim.Resíduo/" + Situação
                        EndIf
                    EndIf
                    aTail(aCols)[nX] := cSituaca
                ElseIf aHeader[nX][02] == "bCR_NOMELIB"
                    aTail(aCols)[nX] := UsrRetName((cAliasSCR)->CR_USERLIB)
                ElseIf Alltrim(aHeader[nX][02]) == "CR_OBS"//Posicionar para ler
                    If lRegraItem
                        DBM->(DbGoto((cAliasSCR)->DBMRECNO))
                        aTail(aCols)[nX] := DBM->DBM_XOBSER
                    Else
                        SCR->(dbGoto((cAliasSCR)->SCRRECNO))
                        aTail(aCols)[nX] := SCR->CR_OBS
                    EndIf
                ElseIf ( aHeader[nX][10] != "V")
                    aTail(aCols)[nX] := FieldGet(FieldPos(aHeader[nX][2]))
                EndIf
            Next nX
            aTail(aCols)[Len(aHeader)+1] := .F.

            (cAliasSCR)->(dbSkip())
        EndDo

        If !Empty(aCols)
            n:=	 IIF(n > Len(aCols), Len(aCols), n)  // Feito isto p/evitar erro fatal(Array out of Bounds).
            DEFINE FONT oBold NAME "Arial" SIZE 0, -12 BOLD
            DEFINE MSDIALOG oDlg TITLE cTitle From 109,095 To 400,600 OF oMainWnd PIXEL	 //"Aprovacao do Pedido de Compra // Contrato"
            @ 005,003 TO 032,250 LABEL "" OF oDlg PIXEL
            If !(cTipoDoc $ "MD|RV|CT|IC|IM")
                @ 015,007 SAY cTitDoc OF oDlg FONT oBold PIXEL SIZE 046,009 // "Pedido" / "Contrato" / "Nota Fiscal"
                @ 014,041 MSGET cNumDoc PICTURE "" WHEN .F. PIXEL SIZE 150,009 OF oDlg FONT oBold
                If !(cTipoDoc $ "NF|PV|DV")
                    @ 015,095 SAY Iif(cTipoDoc$"SC|SA","Solicitante ",OemToAnsi("Comprador")) OF oDlg PIXEL SIZE 045,009 FONT oBold //105 -> "Solicitante " 013->"Comprador"
                    @ 014,138 MSGET cComprador PICTURE "" WHEN .F. of oDlg PIXEL SIZE 103,009 FONT oBold
                EndIF
            Else
                @ 015,007 SAY cTitDoc OF oDlg FONT oBold PIXEL SIZE 046,009 // "Medicao"
                @ 014,035 MSGET cNumDoc PICTURE "" WHEN .F. PIXEL SIZE 50,009 OF oDlg FONT oBold

                @ 015,095 SAY cAprovador OF oDlg PIXEL SIZE 045,009 FONT oBold //"Aprovador"
                @ 014,138 MSGET cComprador PICTURE "" WHEN .F. of oDlg PIXEL SIZE 103,009 FONT oBold
            EndIf

            @ 132,008 SAY 'Situacao :' OF oDlg PIXEL SIZE 052,009 //'Situacao :'
            @ 132,038 SAY cStatus OF oDlg PIXEL SIZE 120,009 FONT oBold
            @ 132,205 BUTTON 'Fechar' SIZE 035 ,010  FONT oDlg:oFont ACTION (oDlg:End()) OF oDlg PIXEL  //'Fechar'
            oGet:= MSGetDados():New(038,003,120,250,nOpcx,,,"")
            oGet:Refresh()
            @ 126,002 TO 127,250 LABEL "" OF oDlg PIXEL
            ACTIVATE MSDIALOG oDlg CENTERED
        Else
            Aviso("Atencao",cHelpApv,{"Voltar"}) //"Atencao"###"Este pedido nao possui controle de aprovacao."###"Voltar"
        EndIf

        (cAliasSCR)->(dbCloseArea())

        If lStatus
            aHeader := aClone(aSavHead)
            aCols := aClone(aSavCols)
            N := nSavN
        EndIf
    Else
        Aviso("Atencao",cHelpApv,{"Voltar"}) //"Atencao"###"Este Documento nao possui controle de aprovacao."###"Voltar"
    EndIf

    dbSelectArea(cAlias)
    RestArea(aArea)

Return NIL

/*/{Protheus.doc} MtVerTipcom
Retorna se o campo CR_TIPCOM está preenchido (tratamento registros incluidos antes de 01/02/2023).

@author Rafael Riego
@since  30/01/2023
@obs    Cópia da função MtVerTipcom do fonte MATXALC.PRX.
@Param  cNum, character, Numero do documento
@Param  cTipo, character, alias (SC ou IP)
@return logical
/*/
Static Function MtVerTipcom(cNum As Character, cTipo As Character) As Logical

    Local lRet          := .F.
    Local cQuery        := ""
    Local cAliasTmp     := ""
    Local lPosCrTipo    := SCR->(FieldPos("CR_TIPCOM")) > 0

    If lPosCrTipo
        cAliasTmp := GetNextAlias()

        cQuery := " SELECT COUNT(CR_TIPCOM) QTD "
        cQuery += " FROM " + RetSqlName("SCR") + " SCR"
        cQuery += " WHERE "
        cQuery += " SCR.CR_FILIAL= '"   + FwXFilial("SCR")  + "' AND "
        cQuery += " SCR.CR_NUM = '"     + cNum              + "' AND "
        cQuery += " SCR.CR_TIPO = '"    + cTipo             + "' AND "
        cQuery += " SCR.CR_TIPCOM <> ' ' "

        cQuery := ChangeQuery(cQuery)
        DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasTmp)

        lRet := (cAliasTmp)->(QTD) > 0
        (cAliasTmp)->(DbCloseArea())
    EndIf

Return lRet

/*/{Protheus.doc} RetStatus
Retorna status customizado com base no documento/tipo de documento informado.

@author Rafael Riego
@since  12/02/2025
@Param  cNumDocum, character, número do documento
@Param  cTipoDoc, character, tipo do documento (SC ou IM)
@return character, texto do status/situação do documento
/*/
Static Function RetStatus(cNumDocum As Character, cTipoDoc As Character) As Character

    Local cAliasDBM     As Character
    Local cStatus       As Character
    Local cQuery        As Character
    Local lPendente     As Logical
    Local lRejeitado    As Logical
    Local lAprovado     As Logical

    cStatus     :=  ""
    lPendente   := .F.
    lRejeitado  := .F.
    lAprovado   := .F.

    cQuery := " SELECT DISTINCT DBM_ITEM, DBM_XSTATU "
    cQuery += " FROM " + RetSQLName("DBM") + " DBM "
    cQuery += " WHERE "
    cQuery += " DBM.D_E_L_E_T_ = ? "
    cQuery += " AND DBM.DBM_FILIAL = ? "
    cQuery += " AND DBM.DBM_NUM = ? "
    cQuery += " AND DBM.DBM_TIPO = ? "
    cQuery += " AND DBM.DBM_XSTATU NOT IN (?, ?) " // não é necessário o aprovado/rejeitado por outro usuário
    cQuery += " ORDER BY DBM_ITEM, DBM.DBM_XSTATU "
    cQuery := ChangeQuery(cQuery)

    cAliasDBM := MPSysOpenQuery(cQuery,,,, {Space(1), FwXFilial("DBM"), cNumDocum, cTipoDoc, "05", "07"})

    //01=Aguardando nivel anterior;02=Pendente;03=Liberado;04=Bloqueado;06=Rejeitado
    If (cAliasDBM)->(!(EoF()))
        While (cAliasDBM)->(!(EoF()))
            If (cAliasDBM)->DBM_XSTATU $ "01/02" //aguardando nível anterior/pendente no nível
                lPendente := .T.
            ElseIf (cAliasDBM)->DBM_XSTATU == "03" //100% aprovado
                lAprovado := .T.
            ElseIf (cAliasDBM)->DBM_XSTATU $ "04/06" //rejeitado
                lRejeitado := .T.
            EndIf
            (cAliasDBM)->(DbSkip())
        End

        (cAliasDBM)->(DbCloseArea())

        If lPendente // se alguma pendência
            cStatus := "Aguardando liberação(ões)"
        ElseIf lRejeitado .And. lAprovado // sem pendência, com uma rejeição/bloqueio e uma aprovação
            cStatus := "Aprovado/Rejeitado e/ou Bloqueado"
        ElseIf lRejeitado // sem pendência, sem aprovação, apenas rejeição/bloqueio
            cStatus := "Rejeitado e/ou Bloqueado" 
        ElseIf lAprovado  // apenas 100% aprovados
            cStatus := "Aprovado"
        EndIf
    Else
        cStatus := "Documento aprovado"
    EndIf

Return cStatus
