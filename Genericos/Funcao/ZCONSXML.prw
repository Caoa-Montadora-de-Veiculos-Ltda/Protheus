#INCLUDE "RESTFUL.CH"
#INCLUDE "TOPCONN.CH" 
#INCLUDE "TBICONN.CH"
#INCLUDE "TOTVS.CH"
  
/*/{Protheus.doc} ZCONSXML
    Funcao generica de consulta XML no TSS e TOTVSColoboracao
    @type   User Function
    @author Cintia Araujo
    @since  06/12/2024
    @version 12
/*/
User Function ZCONSXML(cDocumento, cSerie)

	Local cIdEnt := ''
	Local XmlNf  := ''
    cError       := '' 
    
    Default cDocumento := '' 
    Default cSerie     := '' 

	If isConnTSS(@cError)
		cIdEnt := getCfgEntidade(@cError)
	EndIf

	If Empty(cError)
		XmlNf := getXmlNfe(cIdEnt, cDocumento, cSerie )
	Else
		FWAlertError('Conexão com TSS falhou, verificar...')
	EndIf

Return(XmlNf)

/*/{Protheus.doc} getXmlNfe
    Funcao para gerar XML 
    @type   User Function
    @author Cintia Araujo
    @since  06/12/2024
    @version 12
/*/
Static Function getXmlNfe(cIdEnt, cDocumento, cSerie )

    Local oWsRet	as Object
    Local oDocColab	as Object
    Local oXmlNfe	as Object
    Local oWebServ	as Object
    Local nI		as Numeric
    Local cURL		as Character
    Local cVersao	as Character
    Local cXmlRet	as Character
    Local cXmlRet64	as Character
    Local lUsaColab as Logical

    Local cAviso		:= ""
    Local cCodRetNFE	:= ""
    Local cDtHrRec		:= ""
    Local cDtHrRec1		:= ""
    Local cErro			:= ""
    Local cModTrans		:= ""
    Local cProtDPEC		:= ""
    Local cProtocolo	:= ""
    Local cMsgNFE		:= ""
    //local cMsgRet		:= ""
    Local cRetDPEC		:= ""
    Local cRetorno		:= ""
    Local dDtRecib		:= CToD("")
    Local nDtHrRec1		:= 0
    Local aRetorno      := {}

    DbSelectArea("SF2")
    SF2->(DbSeek( xFilial("SF2") + cDocumento + cSerie ))

    cXmlRet64 := ''
    lUsaColab := .F.

    lUsaColab := UsaColaboracao('1') 

    if !lUsacolab

        cURL := PadR(GetMv('MV_SPEDURL'), 250)

        oWebServ := WsSpedCfgNFe():New()
        oWebServ:cUSERTOKEN := 'TOTVS'
        oWebServ:cID_ENT    := GetCfgEntidade() 
        oWebServ:cVersao    := '0.00'
        oWebServ:_URL       := AllTrim(cURL) + '/SPEDCFGNFe.apw'

        If(ExecWsRet(oWebServ, 'CFGVersao'))
            cVersao := oWebServ:cCfgVersaoResult
        EndIf

        FreeObj(oWebServ)

        oWebServ := WSNFeSBRA():New()
        oWebServ:cUSERTOKEN			:= 'TOTVS'
        oWebServ:cID_ENT			:= GetCfgEntidade() 
        oWebServ:_URL				:= AllTrim(cURL) + '/NFeSBRA.apw'
        oWebServ:cIdInicial			:= SF2->F2_SERIE + SF2->F2_DOC
        oWebServ:cIdFinal			:= SF2->F2_SERIE + SF2->F2_DOC
        oWebServ:dDataDe			:= SF2->F2_EMISSAO
        oWebServ:dDataAte			:= SF2->F2_EMISSAO
        oWebServ:cCNPJDESTInicial	:= Posicione('SA1', 1, xFilial('SA1') + SF2->F2_CLIENTE + SF2->F2_LOJA, 'A1_CGC')
        oWebServ:cCNPJDESTFinal		:= Posicione('SA1', 1, xFilial('SA1') + SF2->F2_CLIENTE + SF2->F2_LOJA, 'A1_CGC')
        oWebServ:CCHVINICIAL		:= SF2->F2_CHVNFE
        oWebServ:CCHVFINAL			:= SF2->F2_CHVNFE  
        oWebServ:nDiasparaExclusao	:= 0


        cXmlRet	:= ""
        If(oWebServ:RETORNAFX())
            oWsRet := oWebServ:oWsRetornaFxResult
            //GAP228 -Integra��o Faturamento Autoware - DAC 07/02/2024
            //Retornar em branco caso n�o tenha dados do XML, n�o colocar Tag, alterado  nfeProc para NFe
            If Len(oWsRet:OWSNOTAS:OWSNFES3) > 0 
                //cXmlRet	:= '<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="' + cVersao + '">'
                cXmlRet	:= '<NFe xmlns="http://www.portalfiscal.inf.br/nfe" versao="' + cVersao + '">'
            Endif
            For nI := 1 To Len(oWsRet:OWSNOTAS:OWSNFES3)
                oXmlNfe := oWsRet:OWSNOTAS:OWSNFES3[nI] 
                cXmlRet	+= AllTrim(oXmlNfe:oWSNFe:cXML) + AllTrim(oXmlNfe:oWSNFe:cXMLPROT)
                FreeObj(oXmlNfe)
            Next nI
            FreeObj(oWsRet)
            //GAP228 -Integra��o Faturamento Autoware - DAC 07/02/2024
            //Retornar em branco caso n�o tenha dados do XML, n�o colocar Tag, alterado  nfeProc para NFe
            If !Empty(cXmlRet)
                //cXmlRet	+= '</nfeProc>'
                cXmlRet	+= '</NFe>'
            Endif    
        EndIf
        cXmlRet64 := cXmlRet
        //  cXmlRet64 := Encode64(cXmlRet)
        FreeObj(oWebServ)
    Else
        oDocColab 			:= ColaboracaoDocumentos():new()
        oDocColab:cModelo	:= "NFE"
        oDocColab:cTipoMov	:= "1"
        oDocColab:cIDERP := SF2->F2_SERIE+SF2->F2_DOC+FwGrpCompany()+FwCodFil()
        aadd(aRetorno,{"","",SF2->F2_SERIE+SF2->F2_DOC,"","","",CToD(""),"","","",""})
        if oDocColab:consultar()
            aDados := ColDadosNf(1,"55") // NF-e
            if !Empty(oDocColab:cXMLRet) // Xml de Retorno da Sefaz
                cRetorno	:= oDocColab:cXMLRet
            else
                cRetorno	:= nil    //oDocColab:cXml// Se nÃ£o foi autorizada nÃ£o usar! 
            endif
            aDadosXml := ColDadosXMl(cRetorno, aDados, @cErro, @cAviso)
            if '<obsCont xCampo="nRegDPEC">' $ cRetorno
                aDadosXml[9] := SubStr(cRetorno,At('<obsCont xCampo="nRegDPEC"><xTexto>',cRetorno)+35,15)
            endif
            cProtocolo		:= aDadosXml[3]
            cModTrans		:= IIF(Empty(aDadosXml[5]),aDadosXml[7],aDadosXml[5])
            cCodRetNFE 		:= aDadosXml[1]
            cMsgNFE 		:= iif (aDadosXml[2]<> nil ,aDadosXml[2],"")
            //cMsgRet			:= aDadosXml[11] 
            //Dados do DEPEC
            If !Empty( aDadosXml[9] )
                cRetDPEC        := cRetorno
                cProtDPEC       := aDadosXml[9]
            EndIf

            If !Empty(cProtocolo)

                cDtHrRec		:= aDadosXml[4]
                nDtHrRec1		:= RAT("T",cDtHrRec)

                If nDtHrRec1 <> 0
                    cDtHrRec1   :=	SubStr(cDtHrRec,nDtHrRec1+1)
                    dDtRecib	:=	SToD(StrTran(SubStr(cDtHrRec,1,AT("T",cDtHrRec)-1),"-",""))
                EndIf

            EndIf

            aRetorno[1][1] := cProtocolo
            aRetorno[1][2] := cRetorno
            aRetorno[1][4] := cRetDPEC
            aRetorno[1][5] := cProtDPEC
            aRetorno[1][6] := cDtHrRec1
            aRetorno[1][7] := dDtRecib
            aRetorno[1][8] := cModTrans
            aRetorno[1][9] := cCodRetNFE
            aRetorno[1][10]:= cMsgNFE
            //aRetorno[1][11]:= cMsgRet 
        endif
        /* Se o Codigo de Retorno da SEFAZ esta preenchido e for maior que 200, entao houve rejeicao por parte da SEFAZ	 - NÃ£o faz parte adicionei teste Caique*/
        /*
        If !Empty(aXML[nX][9]) .AND. Val(aXML[nX][9]) > 200
            
            cNaoAut := "A impressÃ£o do DANFE referente ao Doc/SÃ©rie " + SF2->F2_DOC + "/" + SF2->F2_SERIE + " NÃƒO FOI REALIZADA pelo motivo abaixo:"
            cNaoAut += CRLF + "[" + aXML[nX][9] + ' - ' + aXML[nX][10] + "]"
            cNaoAut += CRLF + "Se possÃ­vel, faÃ§a o ajuste e retransmita a NF-e."

        endif
        */
        cXmlRet64 := cRetorno
        //cXmlRet64 := iif(!Empty(cRetorno), Encode64(cRetorno), cRetorno)   
        FreeObj(oDocColab)
    endif

Return(cXmlRet64)
