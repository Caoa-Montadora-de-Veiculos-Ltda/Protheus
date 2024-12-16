#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"

/*/{Protheus.doc} CMVAUT02
//TODO WS de envio dos dados do carro para autware (Xml Nota Fiscal).
@author marcos cavalaro
@since 25/10/2018
@version 1.0
@type function
/*/

User Function CMVAUT02()
Local cQuery  := ''
Local cRet    := ''
Local cErro   := ''
Local cWsURL  := ''
Local cSoap   := ''
Local lRet    := .F.
Local cRetMsg := ''
Local cXmlNf   := ''


Private _aMatriz := {"01","2010022001"}
Private lIsBlind := IsBlind() .OR. Type("__LocalDriver") == "U"
Private oWsdl


IF lIsBlind

	RpcSetType(3)
	RpcSetEnv(_aMatriz[1],_aMatriz[2])
		
	If !LockByName("CMVAUT02")
		Conout("JOB já em Execução : CMVAUT02 " + DTOC(dDATABASE) + " - " + TIME() )
		RpcClearEnv()
		Return
	EndIf
	
EndIF

cQuery += " SELECT F2.*, F2.R_E_C_N_O_ RECNOF2, A1.A1_CGC, VRJ_PEDCOM, VRJ_TIPVEN, VRK_FILIAL, VRK_PEDIDO "
cQuery += " FROM "+ RetSQLname("SF2") + " F2 "
cQuery += "      JOIN "+ RetSQLname("SA1") + " A1 "
cQuery += "					ON  A1.A1_COD     = F2.F2_CLIENTE "
cQuery += "					AND A1.A1_LOJA    = F2.F2_LOJA 
cQuery += "					AND A1.D_E_L_E_T_ = ' '  "
cQuery += " 				AND A1.A1_FILIAL  = '" + xFilial('SA1') + "'
cQuery += "      LEFT JOIN "+ RetSQLname("VV0") + "  VV0 "
cQuery += "					ON  VV0.VV0_FILIAL = '" + xFilial('VV0') + "' "
cQuery += "                 AND VV0.VV0_CODCLI = F2.F2_CLIENTE "
cQuery += "                 AND VV0.VV0_LOJA   = F2.F2_LOJA  "
cQuery += "                 AND VV0.VV0_NUMNFI = F2.F2_DOC  "
cQuery += "                 AND VV0.VV0_SERNFI = F2.F2_SERIE "
cQuery += "					AND VV0.D_E_L_E_T_ = ' '  "

cQuery += "      JOIN " + RetSQLname("VRK") + " VRK  
cQuery += "					ON    VRK.VRK_FILIAL  = '" + xFilial('VRK') + "'  "
cQuery += "                 AND ( VRK.VRK_NUMTRA  = VV0.VV0_NUMTRA OR SUBSTR(VRK.VRK_NUMTRA,2,9) = F2.F2_DOC) "
cQuery += "                 AND   VRK.D_E_L_E_T_  =' '  "

cQuery += "      JOIN " + RetSQLname("VRJ") + " VRJ 
cQuery += "					ON  VRJ.VRJ_FILIAL    = '" + xFilial('VRJ') + "'  "
cQuery += "                 AND VRJ.VRJ_PEDIDO    = VRK.VRK_PEDIDO "
cQuery += "                 AND VRJ.D_E_L_E_T_=' '  "

cQuery += " 	WHERE   F2.D_E_L_E_T_  = ' '   "
cQuery += "			AND F2.F2_FILIAL   = '" + xFilial('SF2') + "' "
cQuery += "			AND F2.F2_XINTEG   = ' '   "
cQuery += "			AND F2.F2_CHVNFE   <> ' ' "
cQuery += "			AND F2.F2_FIMP     = 'S' "
cQuery += " ORDER BY F2.F2_EMISSAO DESC "

cQuery := ChangeQuery(cQuery)
dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),"qryNF",.T.,.T.)
dbSelectArea("qryNF")

cWsURL:= ALLTRIM(SuperGetMV("CAOA_WS004",.T.,'https://treinamento.caoamontadora.com.br/servicos/v2/NotaFiscal.asmx?wsdl'))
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

	While (qryNF)->(!EOF())
	    cFilAnt := (qryNF)->F2_FILIAL

		IF (qryNF)->F2_EMISSAO <= '20241129'  // UsaColaboracao("1" )
			cXmlNf:= XML_COL( (qryNF)->RECF2 )
		EndIf

		If Empty(cXmlNf)
//	        cXmlNf:= fConsXml((qryNF)->F2_DOC, (qryNF)->F2_SERIE, (qryNF)->F2_EMISSAO, (qryNF)->A1_CGC)
			cXmlNf:= U_ZCONSXML((qryNF)->F2_DOC, (qryNF)->F2_SERIE)
		EndIF
				
		/*
	    IF UsaColaboracao("1" )
	    	cXmlNf:= XML_COL()
	    Else
//	        cXmlNf:= fConsXml(qryNF->F2_DOC, qryNF->F2_SERIE, qryNF->F2_EMISSAO, qryNF->A1_CGC)
			      cXmlNf:= U_ZCONSXML(qryNF->F2_DOC, qryNF->F2_SERIE)
	    EndIF
		*/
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
						SF2->(dbGoto(qryNF->RECNOF2))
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
		U_CAOA_MONITOR( cFilant  ,cRet,'001','004',cErro, Alltrim(qryNF->F2_DOC+qryNF->F2_SERIE) ,'0',cSoap ,qryNF->RECNOF2)
		qryNF->(dbSkip())
	EndDo
EndIF
 
freeObj(oWsdl)               
oWsdl := nil

qryNF->(dbCloseArea())

Return
*********************************************************************************************************
Static Function putTag(cTag,cValor) 
Local cRet := ''

cRet := '<'+cTag+'>'+cValor+'</'+cTag+'>'

Return cRet

**********************************************************************************************************
Static Function fConsXml(cNroDoc, cSerie, dEmissao, cCNPJ )

Local cIdEnt := GetIdEnt()
Local cURLTss:= PADR("http://187.94.53.132:11381/tss_prd",250)//PadR(GetNewPar("MV_SPEDURL","http://"),250) 
Local cCab1
Local cRodap
Local cXml         := ''
Local cDocumento := PadR(cNroDoc, TamSX3('F2_DOC')[1])

cSerie     := PadR(cSerie,  TamSX3('F2_SERIE')[1])


oWS:= WSNFeSBRA():New() 
oWS:cUSERTOKEN        := "TOTVS" 
oWS:cID_ENT           := cIdEnt 
oWS:_URL              := AllTrim(cURLTss)+"/NFeSBRA.apw" 
oWS:oWSNFEID          := NFESBRA_NFES2():New()
oWS:oWSNFEID:oWSNotas := NFESBRA_ARRAYOFNFESID2():New()
aAdd(oWS:oWSNFEID:oWSNotas:oWSNFESID2,NFESBRA_NFESID2():New())
aTail(oWS:oWSNFEID:oWSNotas:oWSNFESID2):cID := (cSerie+cDocumento)
oWS:dDataDe           := StoD(dEmissao) // dDataDe 
oWS:nDiasparaExclusao := 0 

//lOk := oWS:RETORNAFX() 

//oRetorno := oWS:oWsRetornaFxResult 

If oWS:RetornaNotas()
 
   if Len(oWS:oWsRetornaNotasResult:OWSNOTAS:oWSNFES3) > 0 
   
      oXml := oWS:oWsRetornaNotasResult:OWSNOTAS:oWSNFES3[1]:oWSNFE:cXML
                
      cCab1 := '<?xml version="1.0" encoding="UTF-8"?>'
      cCab1 += '<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="4.00">'
      cRodap:= '</nfeProc>' 
      cXml := AllTrim(cCab1) 
      cXml += AllTrim(oXml:oWSNFe:cXML) 
      cXml += AllTrim(oXml:oWSNFe:cXMLPROT) 
      cXml += AllTrim(cRodap) 
    EndIf   

Else
   ConOut(IIf(Empty(GetWscError(3)), GetWscError(1), GetWscError(3))+"...")
EndIf 
 

Return(cXml)

/*
**********************************************************************************************************
Static Function XML_COL()

Local cXml       := ''
Local aInfXml    := {}

SF2->(dbGoto(qryNF->RECNOF2))					

cXML := ""						
aInfXml	:= {}
aInfXml := ColExpDoc(qryNF->F2_SERIE,qryNF->F2_DOC,"NFE",@cXml) 

If aInfXMl[1]
    cXML := aInfXMl[3]
EndIF

Return(cXml)

*/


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

Static Function GetIdEnt(lUsaColab)

local cIdEnt := ""
local cError := ""

Default lUsaColab := .F.

If !lUsaColab
	cIdEnt := getCfgEntidade(@cError)
	If(empty(cIdEnt))
		Aviso("SPED", cError, {"Ok"}, 3)
	EndIf
Else
	If !( ColCheckUpd() )
		Aviso("SPED", "UPDATE do TOTVS Colaboração 2.0 não aplicado. Desativado o uso do TOTVS Colaboração 2.0",{"Ok"},3)
	Else
		cIdEnt := "000000"
	EndIf
endIf

Return(cIdEnt)
