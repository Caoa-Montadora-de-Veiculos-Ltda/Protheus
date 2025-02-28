#INCLUDE "TOTVS.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZREST023
    Recebe o arquivo Json
@type       User Function
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param      param_name, param_type, param_descr
@return     return_var, return_type, return_description
@example    (examples)
@see        (links_or_references) 
/*/
User Function ZREST023(_oJson, _cEmpFil, _cResp, _oJsonRet)

Local _aMsg :=	{}	As Array

Private _aRetMsg 	As Array
Private _aMsgRet 	As Array

Default _cEmpFil := ""
Default _cResp   := ""

Begin Sequence

	Conout( "INICIADO FUNCIONALIDADE ZREST023 em " + DtoC(Date()) + " as " + Time() )
	_aRetMsg := ZREST023Msg()   //Carregar tabela com erros
	_aMsgRet := {}				//carregar msg de errp

	// Processa o arquivo Json 
	If ZREST023PR( @_oJson , _cEmpFil , _cResp )
		//Realiza a consulta com as informacoes do Json
		If 	ZREST023CO( _oJson , @_oJsonRet )
			U_ZRETMsgJson( "ok" ,"" , _oJsonRet)
		Else
			_aMsg := U_ZSetMsgJson()
		Endif 
	EndIf

End Sequence

IF Len( _aMsg ) == 0	//Prevensão forçar o envia da mensagem para o REST
	_aMsg := U_ZSetMsgJson()
EndIf

Conout( "FINALIZADO FUNCIONALIDADE ZREST023 em " + DtoC( Date() ) + " as " + Time() )

Return _aMsg

/*/{Protheus.doc} ZREST023PR
	Valida as informacoes do arquivo Json 
@author 	Victor Gisoldi Matos
@since 		04/01/2025
@version 	1.0
@param 		oJson
@type 		function
@ Obs		Os paremetros de token, empresa e filial serão enviados no cabeçalho reader Json
/*/
Static Function ZREST023PR( _oJson , _cEmpFil , _cResp )

Local _cEmpresa	As Character
Local _cFilAtu	As Character
Local _lRet		As Logical
Local _nPos		As numeric

Begin Sequence

	_cEmpresa	:= ""
	_cFilAtu	:= ""
	_lRet		:= .F.
	_nPos 		:= At( "," , _cEmpFil )

	If _nPos <= 0 
		U_ZRETMsgJson( "empresa" , "nao informada tag empresa" )
        Break
    EndIf
	
	_cEmpresa := SubsTr( _cEmpFil , 1 , _nPos - 1 )
	_cFilAtu  := SubsTr( _cEmpFil , _nPos + 1 )

	If Empty( _cEmpresa )
		U_ZRETMsgJson( "empresa" , "nao informada tag empresa" )
        Break
	Endif
	
	If Empty( _cFilAtu )
		U_ZRETMsgJson( "filial" , "nao informada a filial na tag empresa" )
        Break
	Endif
	
	//Verifica a existencia empresa, para não ficar retornando erro 5, valida se a tabela esta abertar
	If Select("SM0") > 0

		SM0->(DbSetOrder(1))  // M0_CODIGO + M0_CODFIL

		If !SM0->(DbSeek(_cEmpresa+_cFilAtu))
			U_ZRETMsgJson( "empresa" , "Dados da empresa inconsistentes" )
        	Break
		Endif

	Endif
    
	//Tratar abertura da empresa conforme enviado no parametro
	If cEmpAnt <> _cEmpresa .or. cFilAnt <> _cFilAtu

    	RpcClearEnv() 
    	RPCSetType(3) 

    	If !RpcSetEnv( _cEmpresa , _cFilAtu , , , , GetEnvServer() , { } )
			U_ZRETMsgJson( "ambiente" , "Nao foi possivel acessar ambiente" )
        	Break
		Endif

	EndIf
	
	//Verificar se existe cadastro fornecedor , o Genérico não sendo 
	SA2->(DbSetOrder(3))  //FILIAL + CGC
	
	If !SA2->(DbSeek(FWxFilial("SA2")+_cResp))  //.And. _cResp <> STRZero(0,8)  //Deixar passar com tudo zero para validaçoes
		U_ZRETMsgJson( "responsavel" , "Nao Autorizado, Falta Cadastro" )
        Break
	Endif 	
	
	_lRet := ValidOJson( @_oJson , ) // Valida se os itens obrigatórios do Json estão preenchidos

End Sequence

Return _lRet

/*/{Protheus.doc} ZREST023CO
	Realiza a consulta, conforme informacoes recebidas
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param 
@type       function
/*/
Static Function ZREST023CO( _oJson , _oJsonRet )

Local _cAliasPesq	:= GetNextAlias()
Local cTpNf			:= AllTrim(_oJson:GetJsonText("tipo_nf")) 
Local cChave		:= AllTrim(_oJson:GetJsonText("chave_nf")) 
Local cXml			:= ""
Local _lRet			:= .F.
Local _cDocNf		:= ""
Local _cSerieNf		:= ""

Begin Sequence

	//Função para verificar se as informações do Json são válidas
	If !ZRESTValida( _oJson , cTpNf , cChave )
		Break
	Endif

	If Select( (_cAliasPesq) ) > 0
		(_cAliasPesq)->(DbCloseArea())
	EndIf

    iF cTpNf == "S" //Se for NF de Saida
	
		// Query de busca das NFs que possuem a RG Log como transportadora
		cQuery := " SELECT SF2.R_E_C_N_O_ NREGSF2 "															+ CRLF
		cQuery += " FROM "+ RetSQLname("SF2") + " SF2 "                                                     + CRLF
		cQuery += " WHERE SF2.D_E_L_E_T_ = ' ' "                                                            + CRLF
		cQuery += "   AND SF2.F2_CHVNFE = '" + cChave + "' "												+ CRLF  // Buscar pela chave da NFs transmitida
		//cQuery += "   AND SF2.F2_TRANSP IN ('000002', '000003', '000004', '000007', '000009', '000010') "	+ CRLF  // Transportadoras que são da RG Log - Foi solicitado pelo Vinicius da RG, que tirasse, pois possuem NFs que sao transportadas por terceiros
		cQuery += " ORDER BY SF2.F2_EMISSAO DESC " 															+ CRLF
		
		cQuery := ChangeQuery(cQuery) 
		dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),_cAliasPesq,.T.,.T.)

		If (_cAliasPesq)->(Eof())
			U_ZRETMsgJson("erronf","Documento nao encontrado! Chave: " + cChave )
			Break
		EndIf

		SF2->(DbGoto((_cAliasPesq)->NREGSF2))

		_cDocNf		:= SF2->F2_DOC
		_cSerieNf	:= SF2->F2_SERIE

		cXml := CONSUXML( _cDocNf, _cSerieNf, cTpNf) // Funcao que consulta o XML

		_oJsonRet			:= JsonObject():new()
		_oJsonRet["XML"]	:= cXml
	
		_lRet := .T.

    ElseIf cTpNf == "E" //Se for NF de Entrada
	
		// Query de busca das NFs que possuem a RG Log como transportadora
		cQuery := " SELECT SF1.R_E_C_N_O_ NREGSF1 "															+ CRLF
		cQuery += " FROM "+ RetSQLname("SF1") + " SF1 "                                                     + CRLF
		cQuery += " WHERE SF1.D_E_L_E_T_ = ' ' "                                                            + CRLF
		cQuery += "   AND SF1.F1_CHVNFE = '" + cChave + "' "												+ CRLF  // Buscar pela chave da NFs transmitida
		//cQuery += "   AND SF1.F1_TRANSP IN ('000002', '000003', '000004', '000007', '000009', '000010') "	+ CRLF  // Transportadoras que são da RG Log - Foi solicitado pelo Vinicius da RG, que tirasse, pois possuem NFs que sao transportadas por terceiros      
		cQuery += " ORDER BY SF1.F1_EMISSAO DESC " 															+ CRLF
		
		cQuery := ChangeQuery(cQuery) 
		dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),_cAliasPesq,.T.,.T.)

		If (_cAliasPesq)->(Eof())
			U_ZRETMsgJson("erronf","Documento nao encontrado! Chave: " + cChave )
			Break
		EndIf

		SF1->(DbGoto((_cAliasPesq)->NREGSF1))

		_cDocNf		:= SF1->F1_DOC
		_cSerieNf	:= SF1->F1_SERIE

		cXml := CONSUXML( _cDocNf, _cSerieNf, cTpNf) // Funcao que consulta o XML

		_oJsonRet			:= JsonObject():new()
		_oJsonRet["XML"]	:= cXml
	
		_lRet := .T.
	
	Endif

End Sequence 

If !Empty(_cAliasPesq) .And. Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif

return _lRet

/*/{Protheus.doc} ZRESTValida
	Valida os dados redebidos do Json
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param 
@type       function
/*/
Static Function ZRESTValida( _oJson , cTpNf , cChave )

Local _lRet := .F.

Default cTpNf	:= ""
Default cChave	:= ""

Begin Sequence

	//Valida o Tipo da NF
	If !(cTpNf == "S" .OR. cTpNf == "E")
		U_ZRETMsgJson("tipo_nf","O tipo de NF deve ser preenchido com 'S' (Saida), ou 'E' (Entrada) maiúsculo!")
		Break
 	Endif

	//Valida Chave da NF
	If len(cChave) <> 44
		U_ZRETMsgJson("chave_nf","Chave da Nota Fiscal inválida!")
		Break
 	Endif

	_lRet := .T.

End Sequence 

Return _lRet

/*/{Protheus.doc} ValidOJson
    Valida se os itens obrigatórios do Json estão preenchidos
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param      nCode, numeric, descricao
@param      cMsg, characters, descricao
@type       function
/*/
Static Function ValidOJson( _oJson , _cTipo )

Local _lRet		As Logical
Local _aMens 	As Array

//Tem a função de validar os itens obrigatórios neste caso o vabeçalho ZWSRFUN.PRW
_aMens	:= U_ZVLDOBRJ( _oJson , _aRetMsg , /*_lItem*/ , /*_lTodos*/ )
_lRet	:= .T.

If Len(_aMens) > 0
  	_aMsgRet 	:= _aMens
	_lRet		:= .F.	
Endif

Return _lRet

/*/{Protheus.doc} ZREST023Msg
    Carrega Numero do Erro para retorno
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param      _aMsg , array , descrição
@type       function

Layout que será recebido da RgLog:
{
	"tipo_nf":"S",
	"chave_nf":"52241203471344000177550050005629811437564218"
}
/*/
Static Function ZREST023Msg() // PRECISA DEFINIR O QUE SERÁ RECEBIDO NO JSON

Local _aRet As Array

Begin Sequence

	_aRet := {}

	//			{ Nr Ret , Tags Json		, Item , Obrig	, Descrição	
	Aadd(_aRet, { 100    , "ok"				, .F.  , .F.	, "Consulta realizada com sucesso"		} )

	Aadd(_aRet, { 300	 , "empresa"		, .F.  , .F.	, "Empresa nao informada"				} )
	Aadd(_aRet, { 301	 , "filial"			, .F.  , .F.	, "Filial nao informada"				} )
	Aadd(_aRet, { 302	 , "token"			, .F.  , .F.	, "Token Invalido"						} )
	Aadd(_aRet, { 303	 , "ambiente"		, .F.  , .F.	, "Nao foi possivel acessar ambiente"	} )
	Aadd(_aRet, { 304	 , "responsavel"	, .F.  , .F.	, "Não Autorizado"						} )

	Aadd(_aRet, { 400	 , "chave_nf"		, .F.  , .T.	, "Chave da NF com problemas"			} )
	Aadd(_aRet, { 401	 , "tipo_nf"		, .F.  , .T.	, "Tipo da NF com problemas"			} )

    Aadd(_aRet, { 600	 , "erronf"			, .F.  , .F.	, "Documento nao encontrado"			} )

End Sequence

Return _aRet

/*/{Protheus.doc} ZRETJson
    Retorna Numero do Erro 
@author     Victor Gisoldi Matos
@since      04/01/2025
@version    1.0
@param      _aMsg, array, descrição
@type       function
/*/
Static Function ZRETJson(_cRefMsg, _cMsgRet, _cVar)

Local _nRet := 999
Local _nPos

Default _cMsgRet := ""

Begin Sequence

	If Type("_aRetMsg") <> "A"

		Private _aRetMsg := {}

	EndIf

	If Type("_aMsgRet") <> "A"

		Private _aMsgRet := {}

	EndIf

  	_nPos := Ascan(_aRetMsg,{|x| x[2] == _cRefMsg})

	If _nPos > 0 

		_nRet := _aRetMsg[_nPos,1]

	EndIf	

	If Empty(_cMsgRet) .and. Len(_aRetMsg[_nPos]) >= 5 .and. ValType(_aRetMsg[_nPos,5]) == "C"

		_cMsgRet := _aRetMsg[_nPos,5]+" !"

	Endif	

	Aadd(_aMsgRet, {_nRet,_cMsgRet, _cVar})

End Sequence

Return _nRet

/*/{Protheus.doc} CONSUXML
    Funcao generica de consulta XML no TSS e TOTVSColoboracao
    @type   User Function
    @author Cintia Araujo
    @since  06/12/2024
    @version 12
/*/
Static Function CONSUXML(cDocumento, cSerie, cTpNf) //CONSUXML( _cDocNf, _cSerieNf, cTpNf)

	Local cIdEnt := ''
	Local XmlNf  := ''
    cError       := '' 
    
    Default cDocumento := '' 
    Default cSerie     := '' 

	If isConnTSS(@cError)
		cIdEnt := getCfgEntidade(@cError)
	EndIf

	If Empty(cError)
		If cTpNf == "S" // Busca XML de saida
			XmlNf := getXmlS(cIdEnt, cDocumento, cSerie )
		Else // Busca XML de entrada
			XmlNf := getXmlE(cIdEnt, cDocumento, cSerie )
		EndIf

	Else
		FWAlertError('ConexÃ£o com TSS falhou, verificar...')
	EndIf

Return(XmlNf)

/*/{Protheus.doc} getXmlS
    Funcao para gerar XML 
    @type   User Function
    @author Cintia Araujo
    @since  06/12/2024
    @version 12
/*/
Static Function getXmlS(cIdEnt, cDocumento, cSerie )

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

        cXmlRet	:= '<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="' + cVersao + '">'
        //cXmlRet := ""
    
        If(oWebServ:RETORNAFX())
            
            oWsRet := oWebServ:oWsRetornaFxResult

            For nI := 1 To Len(oWsRet:OWSNOTAS:OWSNFES3)
            
                oXmlNfe := oWsRet:OWSNOTAS:OWSNFES3[nI] 
                cXmlRet	+= AllTrim(oXmlNfe:oWSNFe:cXML) + AllTrim(oXmlNfe:oWSNFe:cXMLPROT)

                FreeObj(oXmlNfe)
                
            Next nI

            FreeObj(oWsRet)

        EndIf

        cXmlRet	+= '</nfeProc>'
        
            cXmlRet64 := cXmlRet
        //  cXmlRet64 := Encode64(cXmlRet)

        FreeObj(oWebServ)

    else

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
                cRetorno	:= nil    //oDocColab:cXml// Se nÃƒÂ£o foi autorizada nÃƒÂ£o usar! 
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

        
        /* Se o Codigo de Retorno da SEFAZ esta preenchido e for maior que 200, entao houve rejeicao por parte da SEFAZ	 - NÃƒÂ£o faz parte adicionei teste Caique*/
        /*
        If !Empty(aXML[nX][9]) .AND. Val(aXML[nX][9]) > 200
            
            cNaoAut := "A impressÃƒÂ£o do DANFE referente ao Doc/SÃƒÂ©rie " + SF2->F2_DOC + "/" + SF2->F2_SERIE + " NÃƒÆ’O FOI REALIZADA pelo motivo abaixo:"
            cNaoAut += CRLF + "[" + aXML[nX][9] + ' - ' + aXML[nX][10] + "]"
            cNaoAut += CRLF + "Se possÃƒÂ­vel, faÃƒÂ§a o ajuste e retransmita a NF-e."

        endif
        */

        cXmlRet64 := iif(!Empty(cRetorno), Encode64(cRetorno), cRetorno)   

        FreeObj(oDocColab)

    endif

Return(cXmlRet64)

/*/{Protheus.doc} getXmlE
    Funcao para gerar XML 
    @type   User Function
    @author Cintia Araujo
    @since  06/12/2024
    @version 12
/*/
Static Function getXmlE(cIdEnt, cDocumento, cSerie )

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

    DbSelectArea("SF1")
    SF1->(DbSeek( xFilial("SF1") + cDocumento + cSerie ))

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
        oWebServ:cIdInicial			:= SF1->F1_SERIE + SF1->F1_DOC
        oWebServ:cIdFinal			:= SF1->F1_SERIE + SF1->F1_DOC
        oWebServ:dDataDe			:= SF1->F1_EMISSAO
        oWebServ:dDataAte			:= SF1->F1_EMISSAO
        oWebServ:cCNPJDESTInicial	:= Posicione('SA1', 1, xFilial('SA1') + SF1->F1_FORNECE + SF1->F1_LOJA, 'A1_CGC')
        oWebServ:cCNPJDESTFinal		:= Posicione('SA1', 1, xFilial('SA1') + SF1->F1_FORNECE + SF1->F1_LOJA, 'A1_CGC')
        oWebServ:CCHVINICIAL		:= SF1->F1_CHVNFE
        oWebServ:CCHVFINAL			:= SF1->F1_CHVNFE  
        oWebServ:nDiasparaExclusao	:= 0

        cXmlRet	:= '<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="' + cVersao + '">'
        //cXmlRet := ""
    
        If(oWebServ:RETORNAFX())
            
            oWsRet := oWebServ:oWsRetornaFxResult

            For nI := 1 To Len(oWsRet:OWSNOTAS:OWSNFES3)
            
                oXmlNfe := oWsRet:OWSNOTAS:OWSNFES3[nI] 
                cXmlRet	+= AllTrim(oXmlNfe:oWSNFe:cXML) + AllTrim(oXmlNfe:oWSNFe:cXMLPROT)

                FreeObj(oXmlNfe)
                
            Next nI

            FreeObj(oWsRet)

        EndIf

        cXmlRet	+= '</nfeProc>'
        
            cXmlRet64 := cXmlRet
        //  cXmlRet64 := Encode64(cXmlRet)

        FreeObj(oWebServ)

    else

        oDocColab 			:= ColaboracaoDocumentos():new()
        oDocColab:cModelo	:= "NFE"
        oDocColab:cTipoMov	:= "1"
        oDocColab:cIDERP := SF1->F1_SERIE+SF1->F1_DOC+FwGrpCompany()+FwCodFil()

        aadd(aRetorno,{"","",SF1->F1_SERIE+SF1->F1_DOC,"","","",CToD(""),"","","",""})

        if oDocColab:consultar()
            aDados := ColDadosNf(1,"55") // NF-e

            if !Empty(oDocColab:cXMLRet) // Xml de Retorno da Sefaz
                cRetorno	:= oDocColab:cXMLRet
            else
                cRetorno	:= nil    //oDocColab:cXml// Se nÃƒÂ£o foi autorizada nÃƒÂ£o usar! 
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

        
        /* Se o Codigo de Retorno da SEFAZ esta preenchido e for maior que 200, entao houve rejeicao por parte da SEFAZ	 - NÃƒÂ£o faz parte adicionei teste Caique*/
        /*
        If !Empty(aXML[nX][9]) .AND. Val(aXML[nX][9]) > 200
            
            cNaoAut := "A impressÃƒÂ£o do DANFE referente ao Doc/SÃƒÂ©rie " + SF2->F2_DOC + "/" + SF2->F2_SERIE + " NÃƒÆ’O FOI REALIZADA pelo motivo abaixo:"
            cNaoAut += CRLF + "[" + aXML[nX][9] + ' - ' + aXML[nX][10] + "]"
            cNaoAut += CRLF + "Se possÃƒÂ­vel, faÃƒÂ§a o ajuste e retransmita a NF-e."

        endif
        */

        cXmlRet64 := iif(!Empty(cRetorno), Encode64(cRetorno), cRetorno)   

        FreeObj(oDocColab)

    endif

Return(cXmlRet64)
