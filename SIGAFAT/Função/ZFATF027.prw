#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"

/*/{Protheus.doc} CMVAUT04
//TODO WS de envio dos dados do status do atendimento 
@author marcos cavalaro
@since 25/10/2018
@version 1.0
@type function
/*/

User Function ZFATF027(_cDoc, _cSerie, _aEmpFil) 

    Local cQuery      := ''
    Local cRet        := ''
    Local cErro       := ''
    Local cWsURL      := ''
    Local cSoap       := ''
    Local lRet        := .F.
    Local cRetMsg     := ''
    Local cXmlNf      := ''
    Local lGera       := ''
	Local aParamBox   := {}
	Local aRet        := {}    
	Local cIDParambox := "ZFATF027A"
    
    Private lIsBlind  := IsBlind() .OR. Type("__LocalDriver") == "U"
    Private oWsdl

 //   Default _aEmpFil  := {"01","2010022001"}
    Default _aEmpFil  := {"02","2020012001"}
    Default _cDoc     := Space(9)
    Default _cSerie   := Space(3)

    If lIsBlind
        RpcSetType(3)
        RpcSetEnv(_aEmpFil[1],_aEmpFil[2])
                
        MV_PAR01 := CtoD("02/12/2024")    
        MV_PAR02 := CtoD("17/12/2024")
        MV_PAR03 := "9  "        
        MV_PAR04 := "         "  //000185850"
        MV_PAR05 := "9  "
        MV_PAR06 := "ZZZZZZZZZ"
        
    Else
        IDParambox := ProcName()+"A"

        AADD( aParamBox, {1, "Emissão de"    , FirstDay(dDataBase)                  , "", "", ""   , "", 060, .F. })	//MV_PAR01
        AADD( aParamBox, {1, "Emissão ate"   , dDataBase                            , "", "", ""   , "", 060, .F. })	//MV_PAR02
        AADD( aParamBox, {1, "Serie de"      , Space(TAMSX3('F2_SERIE')[1])         , "", "", "SF2", "", 060, .F. })	//MV_PAR03
        AADD( aParamBox, {1, "Nota de"       , Space(TAMSX3('F2_DOC')[1])           , "", "", "SF2", "", 060, .F. })	//MV_PAR04
        AADD( aParamBox, {1, "Serei ate"     , Replicate('Z',TAMSX3('F2_SERIE')[1]) , "", "", "SF2", "", 060, .F. })	//MV_PAR05
        AADD( aParamBox, {1, "Nota ate"      , Replicate('Z',TAMSX3('F2_DOC')[1])   , "", "", "SF2", "", 060, .F. })	//MV_PAR06
        
        If ParamBox(aParamBox,"INTEGRACAO NOTAS - AUTOWARE",@aRet,/*bOk*/,/*aButtons*/,.T./*lCentered*/,/*nPosX*/,/*nPosy*/,/*oDlgWizard*/,cIDParambox /*cLoad*/,.T./*lCanSave*/,.T./*lUserSave*/)       
            lGera := .F.
        Else
            Return(.T.)
        EndIf
    EndIf 
    
    If _aEmpFil[01] == "01"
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
        cQuery += CRLF + "	        AND F2.F2_EMISSAO  BETWEEN '"+ DtoS(MV_PAR01) +"' AND '"+ DtoS(MV_PAR02) +"'"
        cQuery += CRLF + "	        AND F2.F2_SERIE    BETWEEN '" + MV_PAR03 +"' AND '"+ MV_PAR05 +"'"
        cQuery += CRLF + "	        AND F2.F2_DOC      BETWEEN '" + MV_PAR04 +"' AND '"+ MV_PAR06 +"'"
        cQuery += CRLF + "          AND F2.D_E_L_E_T_  = ' '"                

        cQuery += CRLF + " ORDER BY F2.F2_EMISSAO DESC "

        cQuery := ChangeQuery(cQuery)
        dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),"qryNF",.T.,.T.)
        dbSelectArea("qryNF")

        cWsURL:= ALLTRIM(SuperGetMV("CAOA_WS004",.T.,'https://treinamento.caoamontadora.com.br/servicos/v2/NotaFiscal.asmx?wsdl')) //http://10.120.41.104/servicos/v2/NotaFiscal.asmx?wsdl 

        qryNF->(dbGoTop())
        nRrgistr:= 0
        nTotReg := 0
        qryNF->(DbEval( {|| nTotReg++ }))

        DBSelectArea("SF2")
        
        qryNF->(dbGoTop())

        IF qryNF->(!EOF())
            oWsdl := TWsdlManager():New()
            oWsdl:lSSLInsecure := .T.

            If !oWsdl:ParseURL( cWsURL )
                cRet  := '2'
                cErro := 'Não foi possivel acessar o WSDL '+oWsdl:cError
                U_CAOA_MONITOR( cFilant,cRet,'001','004',cErro,'','0',cSoap ,0)
                freeObj(oWsdl)
                oWsdl := nil
                qryNF->(dbCloseArea())
                Return
            EndIF

            aOps := oWsdl:ListOperations()
            If !oWsdl:SetOperation('Enviar')
                cRet  := '2'
                cErro := 'Não foi possivel setar a Operação Enviar '+oWsdl:cError
                U_CAOA_MONITOR( cFilant  ,cRet,'001','004',cErro,'','0',cSoap ,0)
                freeObj(oWsdl)
                oWsdl := nil
                qryNF->(dbCloseArea())
                Return
            EndIF

            While qryNF->(!EOF())
                cFilAnt := qryNF->F2_FILIAL
                nRrgistr++

                SF2->(dbGoto( qryNF->RECF2 ))	
                
                cXmlNf:= ""
                
                IF qryNF->F2_EMISSAO <= '20241129'  // UsaColaboracao("1" )
                    cXmlNf:= XML_COL( qryNF->RECF2 )
                EndIf

                If Empty(cXmlNf)
                 // cXmlNf:= fConsXml(qryNF->F2_DOC, qryNF->F2_SERIE, qryNF->F2_EMISSAO, qryNF->A1_CGC)
                    cXmlNf:= U_ZCONSXML( qryNF->F2_DOC, qryNF->F2_SERIE)
                EndIF

                cSoap := ''

                IF !Empty(cXmlNf)
                    cXMLnf := Encode64(cXmlNf)
                    cSoap := " "
                    cSoap := "<?xml version='1.0' encoding='UTF-8' standalone='no' ?>                         "
                    //cSoap += '<x:Envelope xmlns:x="http://schemas.xmlsoap.org/soap/envelope/" xmlns="http://tempuri.org/">'
                    cSoap += '<x:Envelope xmlns:x="http://www.w3.org/2003/05/soap-envelope"  xmlns="http://tempuri.org/">'
                    cSoap += "    <x:Body>                                                             "
                    cSoap += "        <Enviar                                                                "
                    cSoap += '            xmlns="http://tempuri.org/">                                        '
                    cSoap += "            <ListaNotaFiscal>                                                       "
                    cSoap += "                <DadosNotaFiscal>                                                   "
                    cSoap += putTag('xmlDANFE',cXMLnf)
                    cSoap += putTag('tipo',           Alltrim(qryNF->VRJ_TIPVEN))
                    //cSoap += putTag('tipo', 'vendaVeiculoVarejo')
                    //cSoap += putTag('Pedido',VRJ->VRJ_PEDCOM)
                    cSoap += "                </DadosNotaFiscal>                                                  "
                    cSoap += "            </ListaNotaFiscal>                                                      "
                    cSoap += "        </Enviar>                                                               "
                    cSoap += "    </x:Body>                                                            "
                    cSoap += "</x:Envelope>                                                            "
                    
                    lRet := oWsdl:SendSoapMsg(cSoap)
                    IF !lRet
                        cRet  := '2'
                        cErro := 'Não foi possivel enviar o XML '+oWsdl:cError
                    Else
                        cRetMsg := Upper( oWsdl:GetSoapResponse() )
                        cRetMsg := GetSimples( cRetMsg , "<RETORNOWSNOTAFISCALDADOS>", "</RETORNOWSNOTAFISCALDADOS>" )
                        cCdRet  := GetSimples( cRetMsg , "<CDRETORNO>", "</CDRETORNO>" )
                        cDsRet  := GetSimples( cRetMsg , "<DSRETORNO>", "</DSRETORNO>" )
                        IF Empty(cRetMsg)
                            cRet  := '2'
                            cErro := 'Não encontrado mensagem de retorno'
                        Else
                            If Alltrim(cCdRet) == "1" .OR. Alltrim(cCdRet) == "0"
                                cRet  := '1'
                                cErro := 'Integrado com sucesso'
                                dbSelectArea("SF2")
                                SF2->(dbGoto(qryNF->RECF2))
                                RecLock("SF2",.F.)
                                SF2->F2_XINTEG := 'I'
                                SF2->(MsUnlock())
                            Else
                                cRet  := '2'
                                cErro := Alltrim(cCdRet)+'-'+Alltrim(cDsRet)
                            EndIF
                        EndIF
                    Endif
                Else
                    cRet  := '2'
                    cErro := 'Não foi possivel gerar o  XML !'
                EndIF
                
                U_CAOA_MONITOR( cFilant  ,cRet,'001','004',cErro, Alltrim(qryNF->F2_DOC+qryNF->F2_SERIE) ,'0',cSoap ,qryNF->RECF2)

                qryNF->(dbSkip())
            EndDo
        EndIF
        
        freeObj(oWsdl)               
        oWsdl := nil

        qryNF->(dbCloseArea())
    Else
        qryNF := GetNextAlias()

        cQuery := CRLF + "SELECT F2.*, F2.R_E_C_N_O_ RECF2, VS1_FILIAL, VS1_NUMNFI, VS1_SERNFI, VS1_CLIFAT, VS1_LOJA, VS1_XTPPED, VS1_NUMPED,A1_CGC" 
        cQuery += CRLF + "  FROM "+ RetSQLname("SF2") +" F2," + RetSQLname("VS1") +" VS1 "     
        
        cQuery += CRLF + " INNER JOIN "+ RetSQLname("SA1") +" A1 "
        cQuery += CRLF + "    ON A1.A1_COD      = VS1.VS1_CLIFAT "
        cQuery += CRLF + "   AND A1.A1_LOJA     = VS1.VS1_LOJA"
        cQuery += CRLF + "   AND A1.D_E_L_E_T_  =   ' '"

        cQuery += CRLF + " WHERE F2.F2_FILIAL   = '" + xfilial("SF2") + "'"  
        cQuery += CRLF + "   AND F2.F2_CHVNFE   <> ' '"               
        cQuery += CRLF + "   AND F2.F2_FIMP     = 'S' "               
        cQuery += CRLF + "	 AND F2.F2_XINTEG   = ' '   "
        cQuery += CRLF + "	 AND F2.F2_EMISSAO  BETWEEN '"+ DtoS(MV_PAR01) +"' AND '"+ DtoS(MV_PAR02) +"'"
        cQuery += CRLF + "	 AND F2.F2_SERIE    BETWEEN '" + MV_PAR03 +"' AND '"+ MV_PAR05 +"'"
        cQuery += CRLF + "	 AND F2.F2_DOC      BETWEEN '" + MV_PAR04 +"' AND '"+ MV_PAR06 +"'"
        cQuery += CRLF + "   AND F2.D_E_L_E_T_  = ' '"                

        cQuery += CRLF + "   AND VS1.VS1_FILIAL = '" + xfilial("VS1") + "'"  
        cQuery += CRLF + "   AND VS1.VS1_CLIFAT = F2.F2_CLIENTE"         
        cQuery += CRLF + "   AND VS1.VS1_LOJA   = F2.F2_LOJA"         
        cQuery += CRLF + "   AND VS1.VS1_NUMNFI = F2.F2_DOC"         
        cQuery += CRLF + "   AND VS1.VS1_SERNFI = F2.F2_SERIE"         
        cQuery += CRLF + "   AND VS1.D_E_L_E_T_ = ' '     "                  

        cQuery += CRLF + " ORDER BY F2.F2_EMISSAO DESC "               

        cQuery := ChangeQuery(cQuery)
        dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),"qryNF",.T.,.T.)
        dbSelectArea("qryNF")

        cWsURL:= ALLTRIM(SuperGetMV("CAOA_WS004",.T.,'https://treinamento.caoamontadora.com.br/servicos/v2/NotaFiscal.asmx?wsdl'))  //http://10.120.41.104/servicos/v2/NotaFiscal.asmx?wsdl 

        qryNF->(dbGoTop())
        nRrgistr:= 0
        nTotReg := 0
        qryNF->(DbEval( {|| nTotReg++ }))

        qryNF->(dbGoTop())

        IF qryNF->(!EOF())
            oWsdl := TWsdlManager():New()
            oWsdl:lSSLInsecure := .T.

            If !oWsdl:ParseURL( cWsURL )
                cRet  := '2'
                cErro := 'Não foi possivel acessar o WSDL '+oWsdl:cError
                U_CAOA_MONITOR( cFilant,cRet,'001','004',cErro,'','0',cSoap ,0)
                freeObj(oWsdl)
                oWsdl := nil
                qryNF->(dbCloseArea())
                Return
            EndIF

            aOps := oWsdl:ListOperations()

            If !oWsdl:SetOperation('Enviar')
                cRet  := '2'
                cErro := 'Não foi possivel setar a Operação Enviar '+oWsdl:cError
                U_CAOA_MONITOR( cFilant  ,cRet,'001','004',cErro,'','0',cSoap ,0)
                freeObj(oWsdl)
                oWsdl := nil
                qryNF->(dbCloseArea())
                Return
            EndIF

            While qryNF->(!EOF())
                cFilAnt := qryNF->F2_FILIAL
                nRrgistr++

                cXmlNf:= ""

                IF qryNF->F2_EMISSAO <= '20241129'  // UsaColaboracao("1" )
                    cXmlNf:= XML_COL( qryNF->RECF2 )
                EndIf

                If Empty(cXmlNf)
                //  cXmlNf:= fConsXml(qryNF->F2_DOC, qryNF->F2_SERIE, qryNF->F2_EMISSAO, qryNF->A1_CGC)
                    cXmlNf:= U_ZCONSXML( qryNF->F2_DOC, qryNF->F2_SERIE)
                EndIF

                cSoap := ''

                IF !Empty(cXmlNf)
                    cXMLnf := Encode64(cXmlNf)
                    
                    cSoap := " "
                    cSoap := "<?xml version='1.0' encoding='UTF-8' standalone='no' ?>                         "
                    //cSoap += '<x:Envelope xmlns:x="http://schemas.xmlsoap.org/soap/envelope/" xmlns="http://tempuri.org/">'
                    cSoap += '<x:Envelope xmlns:x="http://www.w3.org/2003/05/soap-envelope"  xmlns="http://tempuri.org/">'
                    cSoap += "    <x:Body>                                                             "
                    cSoap += "        <Enviar                                                                "
                    cSoap += '            xmlns="http://tempuri.org/">                                        '
                    cSoap += "            <ListaNotaFiscal>                                                       "
                    cSoap += "                <DadosNotaFiscal>                                                   "
                    cSoap += putTag('xmlDANFE',cXMLnf)
                    cSoap += putTag('tipo',           Alltrim(qryNF->VS1_XTPPED))
                    //cSoap += putTag('tipo', 'vendaVeiculoVarejo')
                    //cSoap += putTag('Pedido',VRJ->VRJ_PEDCOM)
                    cSoap += "                </DadosNotaFiscal>                                                  "
                    cSoap += "            </ListaNotaFiscal>                                                      "
                    cSoap += "        </Enviar>                                                               "
                    cSoap += "    </x:Body>                                                            "
                    cSoap += "</x:Envelope>                                                            "
                    
                    lRet := oWsdl:SendSoapMsg(cSoap)

                    IF !lRet
                        cRet  := '2'
                        cErro := 'Não foi possivel enviar o XML '+oWsdl:cError
                    Else
                        cRetMsg := Upper( oWsdl:GetSoapResponse() )
                        cRetMsg := GetSimples( cRetMsg , "<RETORNOWSNOTAFISCALDADOS>", "</RETORNOWSNOTAFISCALDADOS>" )
                        cCdRet  := GetSimples( cRetMsg , "<CDRETORNO>", "</CDRETORNO>" )
                        cDsRet  := GetSimples( cRetMsg , "<DSRETORNO>", "</DSRETORNO>" )

                        IF Empty(cRetMsg)
                            cRet  := '2'
                            cErro := 'Não encontrado mensagem de retorno'
                        EndIF
                    Endif
                Endif
            qryNF->(dbSkip())
            EndDo
        EndIF
        
        freeObj(oWsdl)               
        oWsdl := nil

        qryNF->(dbCloseArea())
    EndIf

Return

*********************************************************************************************************
Static Function putTag(cTag,cValor) 

    Local cRet := ''

    cRet := '<'+cTag+'>'+cValor+'</'+cTag+'>'

Return cRet


**********************************************************************************************************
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
