#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZWSR023
    WS de envio dos dados da NF para Rglog (Xml Nota Fiscal).
@author 	Victor Gisoldi Matos
@since 		04/01/2025
@version 	1.0
@param		Não utilizado
@return     lRet			, caracter, JSON com tabelas.
@type       class
@client   	CAOA 
@project 	API Saldo em Estoque
			https://tdn.totvs.com/display/tec/DecodeUTF8
			https://jsonformatter.curiousconcept.com/  VERIFICAR SE JSON ESTA CORRETO
			https://jsonlint.com/?code=   //VALIDAR JSON
            https://jsoneditoronline.org/#left=local.sowavu  //estrutura do json
            http://172.28.35.154:45487/rest_des02/ZWSR009
            http://172.28.35.154:45486/rest_des01/ZWSR009
         
Z  -Customizado
WS - Modulo
R  - resT OU W WebServer
023- Sequencial
/*/

WSRESTFUL ZWSR023 DESCRIPTION "Integração RG Log - Consulta Notas Fiscais!" FORMAT APPLICATION_JSON 
	WSMETHOD GET ; 
	        DESCRIPTION "Consulta Notas Fiscais";
	        WSSYNTAX "/ZWSR023"
END WSRESTFUL

WSMETHOD GET WSSERVICE ZWSR023
Local _aRet				:= {}
Local _oJsonRet 		:= Nil
Local _oJson
Local _cAuthorization 
Local _cEmpFil 		
Local _cResp	
Local _cUser 	
Local _cPass 	
Local _nPos

Begin Sequence

    Conout("ZWSR023 - Integração RG Log - Consulta Notas Fiscais - Inicio "+DtoC(date())+" "+Time())
    ::SetContentType('application/json')
	_cAuthorization := Self:GetHeader('Authorization')
	_cEmpFil 		:= Self:GetHeader("tenantid", .F.)
	_cResp			:= Self:GetHeader("Responsavel", .F.)
	_cUser 			:= AllTrim( superGetMv( "CAOA_RES01"	, , "USER_TOTVS"	) )		// Usuario para autenticacao no WS 
	_cPass 			:= AllTrim( superGetMv( "CAOA_RES02"	, , "@IntcaoaSA1!2024!"	) )	// Senha para autenticao no WS 
	
	If Empty(_cUser) .Or. Empty(_cPass)

		_aRet := {302,"Nao Autorizado [Parametros]"}

	Else

		_cChave := _cUser+":"+_cPass

		If _cChave == Decode64(_cAuthorization)

			_oJson := JsonObject():new()
   	 		_oJson:fromJson(DecodeUTF8(Self:GetContent(,.T.)))
			_aRet := U_ZREST023(@_oJson, _cEmpFil, _cResp)

  		Else 

			_aRet := {302,"Nao Autorizado"}

		Endif

	Endif
	
	If ValType(_aRet) <> "A" .Or. Len(_aRet) == 0 

		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= 999
		_oJsonRet['Message']	:= "Problemas em relacao ao retorno Rest, verificar com administrador !"
		::SetResponse( _oJsonRet:ToJson() )
		Break

	EndIf

	If Len(_aRet) > 2

		_oJsonRet := JsonObject():new()

		For _nPos := 1 to len(_aRet)

			_oJsonRet[_aRet[_nPos,2]]	:= _aRet[_nPos,3] // cria o retorno com as chaves e os resultados

		Next

		::SetResponse( _oJsonRet:ToJson() )

	Else

		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= _aRet[1]
		_oJsonRet['Message']	:= _aRet[2]
		::SetResponse( _oJsonRet:ToJson() )

	Endif

End Sequence

FreeObj(_oJson)
FreeObj(_oJsonRet)
Conout("ZWSR023 - integração Autoware - Consulta Notas Fiscais - Final "+DtoC(date())+" "+Time())

Return .T.




    // Não vai ser comunicação via SOAP e sim via REST. Remover o código abaixo e implementar a chamada REST

/*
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

Static Function putTag(cTag,cValor) 

    Local cRet := ''

    cRet := '<'+cTag+'>'+cValor+'</'+cTag+'>'

Return cRet

Return(cXml)
*/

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
