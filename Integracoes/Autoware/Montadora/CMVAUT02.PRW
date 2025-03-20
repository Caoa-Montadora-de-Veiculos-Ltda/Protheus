#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"

/*/{Protheus.doc} CMVAUT02
//TODO WS de envio dos dados do carro para autware (Xml Nota Fiscal).
@author     marcos cavalaro
@since      25/10/2018
@version    1.0
@changed    GAP351 - Fontes com código da Empresa fixos ==> DAC 20/03/2025
            Parametrizar empresa e filial estava fixo
@type function
/*/

User Function CMVAUT02()
    Local cQuery      := ''
    Local cRet        := ''
    Local cErro       := ''
    Local cWsURL      := ''
    Local cSoap       := ''
    Local lRet        := .F.
    Local cRetMsg     := ''
    Local cXmlNf      := ''
    // GAP351 - Fontes com código da Empresa fixos
	Local _cMatriz  := AllTrim(SuperGetMv("CMV_MATE01",.F.,"01;2010022001"))

    Default oSay      := Nil
    Default lJob      := .T.


    //Private _aMatriz  := {"01","2010022001"}
    Private _aMatriz  := StrTokArr2(_cMatriz,";")   //01;2010022001
    
	Private lIsBlind  := IsBlind() .OR. Type("__LocalDriver") == "U"
	Private oWsdl

	IF lIsBlind
		RpcSetType(3)
		RpcSetEnv(_aMatriz[1],_aMatriz[2])
			
		If !LockByName("CMVAUT02")
			Conout("JOB jï¿½ em Execuï¿½ï¿½o : CMVAUT02 " + DTOC(dDATABASE) + " - " + TIME() )
			RpcClearEnv()
			Return
		EndIf	
	EndIF

	cQuery :=        " SELECT F2.*, F2.R_E_C_N_O_ RECF2, A1.A1_CGC, VRJ_PEDCOM, VRJ_TIPVEN, VRK_FILIAL, VRK_PEDIDO " 
	cQuery += CRLF + "   FROM "+ RetSQLname("SF2") + " F2 "
	cQuery += CRLF + "   JOIN "+ RetSQLname("SA1") + " A1 "
	cQuery += CRLF + "     ON  A1.A1_COD     = F2.F2_CLIENTE "
	cQuery += CRLF + "    AND A1.A1_LOJA    = F2.F2_LOJA 
	cQuery += CRLF + "    AND A1.D_E_L_E_T_ = ' '  "
	cQuery += CRLF + "    AND A1.A1_FILIAL  = '" + xFilial('SA1') + "'
	cQuery += CRLF + "   LEFT JOIN "+ RetSQLname("VV0") + "  VV0 "
	cQuery += CRLF + "     ON  VV0.VV0_FILIAL = '" + xFilial('VV0') + "' "
	cQuery += CRLF + "    AND VV0.VV0_CODCLI = F2.F2_CLIENTE "
	cQuery += CRLF + "    AND VV0.VV0_LOJA   = F2.F2_LOJA  "
	cQuery += CRLF + "    AND VV0.VV0_NUMNFI = F2.F2_DOC  "
	cQuery += CRLF + "    AND VV0.VV0_SERNFI = F2.F2_SERIE "
	cQuery += CRLF + "    AND VV0.D_E_L_E_T_ = ' '  "

	cQuery += CRLF + "      JOIN " + RetSQLname("VRK") + " VRK  
	cQuery += CRLF + "					ON    VRK.VRK_FILIAL  = '" + xFilial('VRK') + "'  "
	cQuery += CRLF + "                 AND ( VRK.VRK_NUMTRA  = VV0.VV0_NUMTRA OR SUBSTR(VRK.VRK_NUMTRA,2,9) = F2.F2_DOC) "
	cQuery += CRLF + "                 AND   VRK.D_E_L_E_T_  =' '  "

	cQuery += CRLF + "      JOIN " + RetSQLname("VRJ") + " VRJ 
	cQuery += CRLF + "					ON  VRJ.VRJ_FILIAL    = '" + xFilial('VRJ') + "'  "
	cQuery += CRLF + "                 AND VRJ.VRJ_PEDIDO    = VRK.VRK_PEDIDO "
	cQuery += CRLF + "                 AND VRJ.D_E_L_E_T_=' '  "

	cQuery += CRLF + " 	WHERE   F2.D_E_L_E_T_  = ' '   "
	cQuery += CRLF + "			AND F2.F2_FILIAL   = '" + xFilial('SF2') + "' "
	cQuery += CRLF + "			AND F2.F2_XINTEG   = ' '   "
	cQuery += CRLF + "			AND F2.F2_CHVNFE   <> ' ' "
	cQuery += CRLF + "			AND F2.F2_FIMP     = 'S' "
	cQuery += CRLF + "          AND F2.D_E_L_E_T_  = ' '"                
 
	cQuery += CRLF + " ORDER BY F2.F2_EMISSAO DESC " 
    
    cQuery := ChangeQuery(cQuery) 
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),"qryNF",.T.,.T.)
    dbSelectArea("qryNF")

    cWsURL:= ALLTRIM(SuperGetMV("CAOA_WS004",.T.,'https://treinamento.caoamontadora.com.br/servicos/v2/NotaFiscal.asmx?wsdl')) //http://10.120.41.104/servicos/v2/NotaFiscal.asmx?wsdl 

    qryNF->(dbGoTop())
    nRrgistr:= 0
    nTotReg := 0
    nEnvErro:= 0
    nEnvSuce:= 0
    qryNF->(DbEval( {|| nTotReg++ }))

    DBSelectArea("SF2")
    
    qryNF->(dbGoTop())

    If qryNF->(!EOF())
        oWsdl := TWsdlManager():New()
        oWsdl:lSSLInsecure := .T.

        If !oWsdl:ParseURL( cWsURL )
            cRet  := '2'
            cErro := 'Nï¿½o foi possivel acessar o WSDL '+oWsdl:cError

            U_CAOA_MONITOR( cFilant,cRet,'001','004',cErro,'','0',cSoap ,0)

            If !lJob
                FWAlertError(cErro, "ERRO SOAP - ZFAT027")
            EndIf

            freeObj(oWsdl)
            oWsdl := nil
            qryNF->(dbCloseArea())
            Return
        EndIF

        aOps := oWsdl:ListOperations()
        If !oWsdl:SetOperation('Enviar')
            cRet  := '2'
            cErro := 'Nï¿½o foi possivel setar a Operaï¿½ï¿½o Enviar '+oWsdl:cError

            U_CAOA_MONITOR( cFilant  ,cRet,'001','004',cErro,'','0',cSoap ,0)

            If !lJob
                FWAlertError(cErro, "ERRO SOAP - ZFAT027")
            EndIf

            freeObj(oWsdl)
            oWsdl := nil
            qryNF->(dbCloseArea())
            Return
        EndIF

        While qryNF->(!EOF())
            nRrgistr++

            cFilAnt := qryNF->F2_FILIAL
    
            SF2->(dbGoto( qryNF->RECF2 ))	
            
            cXmlNf:= "" 
            
            IF qryNF->F2_EMISSAO <= '20241129'  // UsaColaboracao("1" )
                cXmlNf:= XML_COL( qryNF->RECF2 )
            EndIf

            If Empty(cXmlNf)
                cXmlNf:= U_ZCONSXML( qryNF->F2_DOC, qryNF->F2_SERIE)
            EndIF

            cSoap := ''

            IF !Empty(cXmlNf) .And. Len(cXmlNf) > 100
                cXMLnf := Encode64(cXmlNf)
                cSoap := " "
                cSoap := "<?xml version='1.0' encoding='UTF-8' standalone='no' ?>                         "
                cSoap += '<x:Envelope xmlns:x="http://www.w3.org/2003/05/soap-envelope"  xmlns="http://tempuri.org/">'
                cSoap += "    <x:Body>                                                             "
                cSoap += "        <Enviar                                                                "
                cSoap += '            xmlns="http://tempuri.org/">                                        '
                cSoap += "            <ListaNotaFiscal>                                                       "
                cSoap += "                <DadosNotaFiscal>                                                   "
                cSoap += putTag('xmlDANFE',cXMLnf)
                If cEmpAnt == "01"
                    cSoap += putTag('tipo',           Alltrim(qryNF->VRJ_TIPVEN))
                Else
                    cSoap += putTag('tipo',           Alltrim(qryNF->VS1_XTPPED))
                EndIf
                cSoap += "                </DadosNotaFiscal>                                                  "
                cSoap += "            </ListaNotaFiscal>                                                      "
                cSoap += "        </Enviar>                                                               "
                cSoap += "    </x:Body>                                                            "
                cSoap += "</x:Envelope>                                                            "
                
                lRet := oWsdl:SendSoapMsg(cSoap)
                IF !lRet
                    cRet  := '2'
                    cErro := 'Nï¿½o foi possivel enviar o XML '+oWsdl:cError
                    nEnvErro++
                Else
                    cRetMsg := Upper( oWsdl:GetSoapResponse() )
                    cRetMsg := GetSimples( cRetMsg , "<RETORNOWSNOTAFISCALDADOS>", "</RETORNOWSNOTAFISCALDADOS>" )
                    cCdRet  := GetSimples( cRetMsg , "<CDRETORNO>", "</CDRETORNO>" )
                    cDsRet  := GetSimples( cRetMsg , "<DSRETORNO>", "</DSRETORNO>" )

                    IF Empty(cRetMsg)
                        cRet  := '2'
                        cErro := 'Nï¿½o encontrado mensagem de retorno'
                        nEnvErro++
                    Else
                        If Alltrim(cCdRet) == "1" .OR. Alltrim(cCdRet) == "0"
                            cRet  := '1'
                            cErro := 'Integrado com sucesso'
                            nEnvSuce++

                            dbSelectArea("SF2")
                            SF2->(dbGoto(qryNF->RECF2))
                            RecLock("SF2",.F.)
                            SF2->F2_XINTEG := 'I'
                            SF2->(MsUnlock())
                        Else
                            cRet  := '2'
                            cErro := Alltrim(cCdRet)+'-'+Alltrim(cDsRet)
                            nEnvErro++
                        EndIF
                    EndIF
                Endif
            Else 
                cRet  := '2'
                cErro := 'Nï¿½o foi possivel gerar o  XML !'
                nEnvErro++
            EndIF
            
            U_CAOA_MONITOR( cFilant  ,cRet,'001','004',cErro, Alltrim(qryNF->F2_DOC+qryNF->F2_SERIE) ,'0',cSoap ,qryNF->RECF2)

            qryNF->(dbSkip())
        EndDo
        
        freeObj(oWsdl)               
        oWsdl := nil

        qryNF->(dbCloseArea())
    EndIf

    If !lJob
        If nTotReg > 0
            FWAlertSuccess(CRLF+"Processados "+ cValToChar(nTotReg) +" Registros"  +CRLF+CRLF+;
                            StrZero(nEnvSuce,6) +" - Registros com sucesso"  +CRLF+;
                            StrZero(nEnvErro,6) +" - Registros com erro"     +CRLF, "Processo finalizado! [ZFATF027] ")
        Else
            FWAlertInfo("Nï¿½o hï¿½ dados para envio", "Verifique parï¿½metros")
        EndIf
    EndIf
Return

*********************************************************************************************************
Static Function putTag(cTag,cValor) 

    Local cRet := ''

    cRet := '<'+cTag+'>'+cValor+'</'+cTag+'>'

Return cRet

Return(cXml)


/*
Static Function XML_COL(RECF2)

    Local _cQCol := ' '
    Local cqxml  := GetNextAlias()
    
    SF2->(dbGoto(RECF2))					

    _cQCol := "SELECT CKOCOL.R_E_C_N_O_ RECCKO " + CRLF 
    _cQCol += "FROM "+ RetSQLname("CKOCOL") + " CKOCOL " + CRLF 
    _cQCol += "    INNER JOIN " + RetSQLname("CKQ") + " CKQ "         + CRLF 
    _cQCol += "        ON CKQ.CKQ_FILIAL  = '" + SF2->F2_FILIAL + "'" + CRLF   
    _cQCol += "		   AND CKQ.CKQ_NUMERO = '" + SF2->F2_DOC    + "'" + CRLF          
    _cQCol += "		   AND RTRIM(LTRIM(CKQ.CKQ_SERIE,'0')) = '" + RTRIM(LTRIM(SF2->F2_SERIE)) + "'"  + CRLF
    _cQCol += "		   AND CKQ.CKQ_TP_MOV = '1'   "    + CRLF
    _cQCol += "		   AND CKQ.CKQ_CODEDI = '170' "    + CRLF
    _cQCol += "		   AND CKQ.CKQ_STATUS = '2'   "    + CRLF 
    _cQCol += "		   AND CKQ.D_E_L_E_T_ = ' '   "    + CRLF
    _cQCol += "WHERE "  + CRLF
    _cQCol += "		CKOCOL.CKO_FILIAL = '" + xFilial("CKOCOL")  + "'" + CRLF
    _cQCol += "		AND CKOCOL.CKO_ARQUIV = CKQ.CKQ_ARQUIV "    + CRLF
    _cQCol += "		AND CKOCOL.CKO_STATUS = CKQ.CKQ_STATUS "    + CRLF 
    _cQCol += "		AND CKOCOL.D_E_L_E_T_ = ' ' "               + CRLF

    _cQCol := ChangeQuery(_cQCol)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,_cQCol),cqxml,.T.,.T.)
    dbSelectArea(cqxml)

    CKO->(dbSetOrder(1))
    CKO->(dbGoTo((cqxml)->RECCKO))           // ir p/ o registro da CKQ  27

    cXMLnf := AllTrim(CKO->CKO_XMLRET)      // Carregar XML

    If Empty(cXMLnf)
        cXMLnf := AllTrim(CKO->CKO_XMLENV)   // Carregar XML
    EndIf

    If Select(cqxml) <> 0
        (cqxml)->(DbCloseArea())
        Ferase(cqxml+GetDBExtension())
    Endif 

Return(cXMLnf)
