#INCLUDE "TOTVS.CH"
#Include "FWMVCDEF.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZRESTSED
@description Serviço de integração Natureza Financeira
@author 	DAC 
@since 		10/04/2026
@version 	undefined
@param		nao utilizado
@type 		User Function
@client   	CAOA 
@return   	_aMsg - Array com retorno Json c?digo e ocorrencia
@project 	GAP613 - Campos Natureza Financeira_RV_2
			https://tdn.totvs.com/display/tec/DecodeUTF8
			https://jsonformatter.curiousconcept.com/  VERIFICAR SE JSON ESTA CORRETO
			https://jsonlint.com/?code=   //VALIDAR JSON
            https://jsoneditoronline.org/#left=local.sowavu  //estrutura do json
			https://tdn.totvs.com/display/public/framework/Configurar+Embedded+Audit+Trail  Audit Trail
			
/*/

User Function ZRESTSED(_oJson, _cEmpFil, _nOpc, _cResp, _aRet )
Local _aMsg				:= {}									As Array
Local _cMsg				:= ""									As Character
//Local cMethod 			:= self:GetMethod()						As Character	

Private _aRetMsg 		:= ZRESTSEDMsg()   						As Array			//Carregar tabela com erros
Private _aMsgRet 		:= {}									As Array			//carregar msg de errp

Default _oJson 			:= ""
Default _cEmpFil 		:= ""
Default _nOpc 			:= 0
Default _cResp	 		:= ""

Begin Sequence
	_cMsg := "ZRESTSED - Recebimento de dados para atualização de cadastro de cliente - REST - Inicio "+DtoC(Date())+" as "+Time()
	U_ZGenConOut( _cMsg, "ZRESTSED")
	_aMsgRet 	:= {}
	//valida json recebido
	If Valtype(_oJson) <> "J"
		U_ZRETMsgJson("jsonerro","formato do json enviado esta invalido ou vazio")
        Break
	Endif 

    If ZRESTSEDPR( @_oJson, _cEmpFil, _nOpc, _cResp, @_aRet )
		U_ZRETMsgJson("ok", "Atualizacao realizada com Sucesso !")
		_aMsg := U_ZSetMsgJson()
	Else
		_aMsg := U_ZSetMsgJson()
	Endif
End Sequence

IF Len(_aMsg) == 0 		//Prevens?o for?ar o envia da mensagem para o REST
	_aMsg := U_ZSetMsgJson()
EndIf
_cMsg := "ZRESTSED - Recebimento de dados para atualização de cadastro de cliente - REST - Final "+DtoC(Date())+" as "+Time()
U_ZGenConOut( _cMsg, "ZRESTSED")
Return _aMsg


/*/{Protheus.doc} ZRESTSEDPR
Recebe 		Json CLIENTE POST 
@author 	DAC
@since 		10/04/2026
@version 	undefined
@param 		oJson
@type 		function
@ Obs		Os paremetros de token, empresa e filial ser?o enviados no cabe?alho reader Json
/*/
Static Function ZRESTSEDPR( _oJson, _cEmpFil, _nOpc,_cResp, _aRet )
Local _lRet			:= .F.											As Logical
Local _cEmpresa     												As Character
Local _cFilAtu      												As Character
Local _nPos															As Numeric

Begin Sequence
	_nPos := At(",", _cEmpFil)
	
	If _nPos <= 0 
		U_ZRETMsgJson("empresa","Tag empresa possui inconsistencias")
        Break
    EndIf
	_cEmpresa := SubsTr(_cEmpFil,1,_nPos-1)
	_cFilAtu  := SubsTr(_cEmpFil,_nPos+1)
	If Empty(_cEmpresa)
		U_ZRETMsgJson("empresa","Tag empresa possui inconsistencias")
        Break
	Endif
	If Empty(_cFilAtu)
		U_ZRETMsgJson("filial","Tag filial possui inconsistencias	")
        Break
	Endif
	//Verifica a existencia empresa, para n?o ficar retornando erro 5, valida se a tabela esta abertar
	If Select("SM0") > 0
		SM0->(DbSetOrder(1))  //M0_CODIGO+M0_CODFIL
		If !SM0->(DbSeek(_cEmpresa+_cFilAtu))
			U_ZRETMsgJson("empresa","Dados da empresa e filial sao inconsistentes")
        	Break
		Endif
	Endif
	//Tratar abertura da empresa conforme enviado no parametro
	If cEmpAnt <> _cEmpresa .or. cFilAnt <> _cFilAtu .Or. cModulo <> "FIN" 
    	RpcClearEnv() 
    	RPCSetType(3) 
    	//If !RpcSetEnv(_cEmpresa, _cFilAtu,,,,GetEnvServer(),{ })
    	If !RpcSetEnv(_cEmpresa, _cFilAtu, , , "FIN")
			U_ZRETMsgJson("ambiente","Nao foi possivel acessar ambiente")
        	Break
		Endif
	EndIf

	If Empty(_cResp)
		U_ZRETMsgJson("responsavel","Tag responsavel possui inconsistencias")
		Break
	Endif

	//Verificar se existe cadastro fornecedor , o Gen?rico n?o sendo 
	//para Fluig não validar
	If AllTrim(_cResp) <> "USER_FLUIG"  //Deixar passar para este usu?rio de integra??o do fluig mesmo que n?o tenha cadastro no protheus, para validar o restante dos campos obrigat?rios do json
		SA2->(DbSetOrder(3))  //FILIAL + CGC
		If !SA2->(DbSeek(FWxFilial("SA2")+_cResp))  //.And. _cResp <> STRZero(0,8)  //Deixar passar com tudo zero para valida?oes
			U_ZRETMsgJson("responsavel","Nao Autorizado, Falta Cadastro")
			Break
		Endif
	Endif 	
	//Executar validaçõ de dados obrigatorios json, para consulta não validar
	If _nOpc <> 2 .And. !ValidOJson(@_oJson, _nOpc)
		Break
	EndIf
	//processa json
	_lRet := ZRESTSEDGR(_oJson, _cEmpresa, _cFilAtu, _nOpc, _cResp, @_aRet)
End Sequence
Return _lRet



/*/{Protheus.doc} ZRESTSEDGR
Gravar dados do oJson no Cliente
@author DAC - Denilso
@since 
@version undefined
@param 
@type function
/*/
Static Function ZRESTSEDGR(_oJson, _cEmpresa, _cFilAtu, _nOpc, _cResp, _aRet)
Local _cCodNatFin														As Character
Local _cMsg																As Character

Local _lRet 		:= .F.												As Logical

Local _nPos																As Numeric

Local _aStruct 															As Array
Local _aSEDMod 															As Array
Local _aError															As Array

Begin Sequence 

	//Fun??o para retorno de c?digos, verificar se existem pais estado e municipio, indiferente do cliente ser ou nao cadastrdos estas informa??es tem que estar fornecidas corretamente
	If !ZRESTSEDValida(_oJson, _nOpc)
		Break
	Endif

	_cCodNatFin	:= Upper(AllTrim(_oJson:GetJsonText("ccodnatfin")))
	//Carrega dados relativo ao jdon
	_aStruct := ZRESTSEDStru()
	If Len(_aStruct) == 0 
		U_ZRETMsgJson("jsonerro","Problemas na estrutura para a montagem do Json natureza financeira "+_cCodNatFin+", verificar com administrador")
		Break
	Endif 

	If _nOpc == 2
		_aRet 	:= ZRESTSEDGet( _aStruct)
		_lRet 		:= .T.
		Break
	Endif 
	//Monta array com estrutura para preenchimento do Json de retorno
	_aSEDMod := {}		
	ZRESTSEDArr(_aStruct, _oJson,  @_aSEDMod )	

	If Len(_aSEDMod) == 0 
		U_ZRETMsgJson("jsonerro","Problemas na estrutura vazia para a montagem do Json natureza financeira "+_cCodNatFin+", verificar com administrador")
		Break
	Endif
  	
 	If _nOpc <> 3	
     	INCLUI :=.F.
		If _nOpc == 4
     		ALTERA :=.T.
		Endif
  	Else
     	INCLUI :=.T.
     	ALTERA :=.F.
  	Endif 
 
	// 1. Carrega o modelo definido na ModelDef
    oModel := FWLoadModel("FINA010")
    // 2. Seta a operação (ex: Forçar Alteração)
    oModel:SetOperation(MODEL_OPERATION_INSERT)
  	// 3. Desativa
   // oModel:DeActivate()

	DbSelectArea("SED")
	Private lMsErroAuto 	:= .F.	// variável que define que o help deve ser gravado no arquivo de log e que as informações estão vindo à partir da rotina automática.
	Private lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
	MSExecAuto({|a, b| FINA010(a, b)}, _aSEDMod, _nOpc)
	MsUnlock()
	//Erro no ExecAuto
	If lMsErroAuto
		_aError		:= {}
		_cMsg 	:= "Erro na criacao d Natureza Financeira  "+ _cCodNatFin + CRLF
		// se estiver em debug, pega o log inteiro do erro para uma analise mais detalhada
		_aError 	:= GetAutoGRLog()
		For _nPos := 1 To Len(_aError)
			If !Empty((AllTrim(_aError[_nPos])))  	
				_cMsg	+= 	Upper(AllTrim(_aError[_nPos])) + CRLF
			EndIf		
		Next _nPos			
		U_ZRETMsgJson("errorexec",_cMsg, "natureza financeira "+_cCodNatFin)
		Break
	Endif
	_lRet := .T.

End Sequence
Return _lRet




/*/{Protheus.doc} ZRESTSEDValida
//Carrega Numero do Erro para retorno
@author DAC - Denilso 
@since 12/04/2026
@version undefined
@param _aMsg, array, descri??o
@type function
/*/
Static Function ZRESTSEDValida(_oJson, _nOpc)
Local _cAliasPesq   	:= GetNextAlias()					As Character
Local _cChaveCST 		:= 'SX'								As Character
Local _cChaveRet 		:= '37'								As Character
Local _cCodNatFin  											As Character
Local _cPaiNatFin 											As Character
Local _ctiponatfin 											As Character
Local _ccodretnatfin 										As Character
Local _cstpisnatfin 										As Character
Local _ccstcofnatfin 										As Character
Local _ccontanatfin 										As Character

Local _lRet 			:= .F.								As Logical

//Local _cOpcJson 											As Character
//Local _nRegSD2 												As Numeric

Begin Sequence 
	//Tem que existir
	
	_cCodNatFin	:= Upper(AllTrim(_oJson:GetJsonText("ccodnatfin")))
	If ValType(_cCodNatFin) <> "C" .Or. _cCodNatFin == "NULL"
		 U_ZRETMsgJson("ccodnatfin","Codigo natureza financeira nao informado ou com formato invalido")
		Break
	Endif
	If Empty(_cCodNatFin)
		U_ZRETMsgJson("ccodnatfin","Codigo natureza financeira nao informado")
	Endif 

	If _nOpc == 0 
		 U_ZRETMsgJson("tpopcadnatfin","Tipo operacao invalida para natureza financeira, não pode ser zerado")
		Break
	Endif
	//Verificar json possue status de inclusão e alteração 
	//_cOpcJson 		:= Upper(AllTrim(_oJson:GetJsonText("tpopcadnatfin")))   //Tipo de Operacao a realizaar	1-Inclusao;2=Alteracao;3=Exclusao
	//If ValType(_cOpcJson) <> "C" .Or. _cOpcJson == "NULL"
	//	_cOpcJson 	:= "0"
	//Endif 

	BeginSql Alias _cAliasPesq
		SELECT SED.R_E_C_N_O_ AS NREGSED  
		FROM %Table:SED% SED
	   	WHERE SED.%notDel%
			AND SED.ED_FILIAL  	= %XFilial:SED%
			AND SED.ED_CODIGO 	= %Exp:_cCodNatFin%
	EndSql
	//validacao verificando se foi enviado json
	If (_cAliasPesq)->(Eof()) .And. (_cAliasPesq)->NREGSED == 0 .And. _nOpc <> 3
		 U_ZRETMsgJson("tpopcadnatfin","Tipo operacao invalida para natureza financeira, registro nao localizado")
		Break
	ElseIf (_cAliasPesq)->(!Eof()) .And. _nOpc == 3 
		 U_ZRETMsgJson("tpopcadnatfin","Tipo operacao inclusao invalida para natureza financeira, registro ja existente")
		Break
	ElseIf (_cAliasPesq)->(!Eof()) .And. _nOpc <> 3 
		SED->(DbGoto((_cAliasPesq)->NREGSED))   //posicionar registro localizado
	Endif
	
	If _nOpc == 2 
		_lRet := .T.
		Break
	Endif
	//Verificar se existe cadastro da natureza financeira validacao do pai da natureza financeira
	_ctiponatfin 	:= Upper(AllTrim(_oJson:GetJsonText("ctiponatfin")))   
	_cPaiNatFin 	:= Upper(AllTrim(_oJson:GetJsonText("cpainatfin")))   
	If ValType(_cPaiNatFin) == "C" .And. !Empty(_cPaiNatFin) .And. _cPaiNatFin <> "NULL" .And. _ctiponatfin <> "NULL" 
		If !Empty(_ctiponatfin) .and. _ctiponatfin <> "2"  //Se for tipo de natureza financeira diferente de nalitica nao permitir	
			U_ZRETMsgJson("ctiponatfin","Tipo operacao "+_ctiponatfin+" invalida para natureza financeira"+_cCodNatFin+", registro nao pode ter Pai")
			Break
		Endif
		(_cAliasPesq)->(DbCloseArea())
		BeginSql Alias _cAliasPesq
			SELECT SED.R_E_C_N_O_ AS NREGSED  
			FROM %Table:SED% SED
		   	WHERE SED.%notDel%
				AND SED.ED_FILIAL  	= %XFilial:SED%
				AND SED.ED_CODIGO 	= %Exp:_cPaiNatFin%
				AND SED.ED_TIPO 	= '1'  						
		EndSql      
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSED == 0
			U_ZRETMsgJson("ctiponatfin","Nao encontrado Pai "+_cPaiNatFin+" para natureza financeira "+_cCodNatFin+", registro nao localizado")
			Break
		Endif
	Endif

	//CST COFINS
	_ccstcofnatfin 	:= Upper(AllTrim(_oJson:GetJsonText("ccstcofnatfin")))   
	If ValType(_ccstcofnatfin) == "C" .And. !Empty(_ccstcofnatfin) .And. _ccstcofnatfin <> "NULL"  
		(_cAliasPesq)->(DbCloseArea())
		BeginSql Alias _cAliasPesq
			SELECT SX5.R_E_C_N_O_ AS NREGSX5
			FROM SX5010 SX5
			WHERE SX5.%notDel%
    			AND SX5.X5_FILIAL 	= %XFilial:SX5%         
    			AND SX5.X5_TABELA   = %Exp:_cChaveCST%  
    			AND SX5.X5_CHAVE  	= %Exp:_ccstcofnatfin%
		EndSql      
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSX5 == 0
			U_ZRETMsgJson("ctiponatfin","Nao encontrado CST COFINS "+_ccstcofnatfin+" para natureza financeira "+_cCodNatFin+", registro nao localizado")
			Break
		Endif
	Endif

	//CST PIS
	_cstpisnatfin 	:= Upper(AllTrim(_oJson:GetJsonText("cstpisnatfin")))   
	If ValType(_cstpisnatfin) == "C" .And. !Empty(_cstpisnatfin) .And. _cstpisnatfin <> "NULL"  
		(_cAliasPesq)->(DbCloseArea())
		BeginSql Alias _cAliasPesq
			SELECT SX5.R_E_C_N_O_ AS NREGSX5
			FROM SX5010 SX5
			WHERE SX5.%notDel%
    			AND SX5.X5_FILIAL 	= %XFilial:SX5%         
    			AND SX5.X5_TABELA   = %Exp:_cChaveCST%  
    			AND SX5.X5_CHAVE  	= %Exp:_cstpisnatfin%
		EndSql      
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSX5 == 0
			U_ZRETMsgJson("ctiponatfin","Nao encontrado CST PIS "+_cstpisnatfin+" para natureza financeira "+_cCodNatFin+", registro nao localizado")
			Break
		Endif
	Endif

	//COD RETENCAO
	//If _oJson:HasProperty("ccodretnatfin")
	_ccodretnatfin 	:= Upper(AllTrim(_oJson:GetJsonText("ccodretnatfin")))   
	If ValType(_ccodretnatfin) == "C" .And. !Empty(_ccodretnatfin) .And. _ccodretnatfin <> "NULL"  
		(_cAliasPesq)->(DbCloseArea())
		BeginSql Alias _cAliasPesq
			SELECT SX5.R_E_C_N_O_ AS NREGSX5
			FROM SX5010 SX5
			WHERE SX5.%notDel%
    			AND SX5.X5_FILIAL 	= %XFilial:SX5%         
    			AND SX5.X5_TABELA   = %Exp:_cChaveRet%  
    			AND SX5.X5_CHAVE  	= %Exp:_ccodretnatfin%
		EndSql      
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSX5 == 0
			U_ZRETMsgJson("ctiponatfin","Nao encontrado COD RETENCAO "+ccodretnatfin+" para natureza financeira "+_cCodNatFin+", registro nao localizado")
			Break
		Endif
	Endif

	//If _oJson:HasProperty("ccontanatfin")
	_ccontanatfin 	:= Upper(AllTrim(_oJson:GetJsonText("ccontanatfin")))   
	If ValType(_ccontanatfin) == "C" .And. !Empty(_ccontanatfin) .And. _ccontanatfin <> "NULL"  
		(_cAliasPesq)->(DbCloseArea())
		BeginSql Alias _cAliasPesq
			SELECT CT1.R_E_C_N_O_ AS NREGCT1
			FROM CT1010 CT1
			WHERE CT1.%notDel%
    			AND CT1.CT1_FILIAL  = %XFilial:CT1%         
    			AND CT1.CT1_CONTA   = %Exp:_ccontanatfin%
		EndSql      
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGCT1 == 0
			U_ZRETMsgJson("ctiponatfin","Nao encontrado Conta Contabil "+_ccontanatfin+" para natureza financeira "+_cCodNatFin+", registro nao localizado")
			Break
		Endif
	Endif

	/*
	_cdedcofnatfin := _oJson:GetJsonText("cdedcofnatfin")
	If ValType(_cdedcofnatfin) == "C" .And. _cdedcofnatfin <> "NULL"  .And. _cdedcofnatfin <> "1"
		U_ZRETMsgJson("cdedcofnatfin","Obrigatorio quando COFINS existir campo  Dedução do COFINS ser igaul 1=Sim  para natureza financeira "+_cCodNatFin+", registro nao localizado")
		Break
	Endif 
	_cdedpisnatfin := _oJson:GetJsonText("cdedpisnatfin")
	If ValType(_cdedpisnatfin) == "C" .And. _cdedpisnatfin <> "NULL"  .And. _cdedpisnatfin <> "1"
		U_ZRETMsgJson("cdedpisnatfin","Obrigatorio quando PIS existir campo  Dedução do COFINS ser igaul 1=Sim  para natureza financeira "+_cCodNatFin+", registro nao localizado")
		Break
	Endif 
	*/

	_lRet := .T.
End Sequence 

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 

Return _lRet



/*/{Protheus.doc} ZRESTSEDArr
Verifica campos alterados no REST caso seja alteracao
@author 	DAC - Denilso
@since 		12/04/2026
@version 	undefined
@param 		
@type function
/*/
Static Function ZRESTSEDArr(_aStruct,  _oJson,  _aSEDMod )
Local _lRet 		:= .T.						As Logical
Local _nPos		                              	As Numeric
Local _cTipo									As Character
Local _cCampo									As Character
Local _aTamSx3									As Array	
Local _aGrava									As Array
Local _xConteudo	                            As Variant

Begin Sequence 
	_aGrava := {}
	For _nPos := 1 To Len(_aStruct)
		//Quaando for assim estes campos serõ somente para controles
		_cTipo := ""
		If _aStruct[_nPos,3] == "0"
			Loop
		//Nese caso o ddo estara no json	
		ElseIf _aStruct[_nPos,3] == "1"
			//caso nã0 exista
			//If !_oJson:HasProperty(_cCampo)
			//	Loop
			//Endif
			_cCampo := _aStruct[_nPos,1]
			_xConteudo := _oJson:GetJsonText(_cCampo)  //Substr para retirar o prefixo do campo no model SA1 que ? A1_ e pegar o nome do campo no json
			_aTamSx3 := TamSX3(_aStruct[_nPos,2])
			If Len(_aTamSx3) >= 3
				_cTipo := _aTamSx3[3]
			Endif
		ElseIf _aStruct[_nPos,3] == "2"
			_xConteudo := _aStruct[_nPos,1]
		Endif

		//Retiro os espacos quando caracter e acentos
		If ValType(_xConteudo) == "C" .And. _xConteudo == "NULL"
			Loop
		ElseIf _cTipo == "C"
			_xConteudo := FwNoAccent(Upper(AllTrim(_xConteudo)))
		ElseIf _cTipo == "N" .And. ValType(_xConteudo) <> "N"
			_xConteudo := Val(_xConteudo)
		ElseIf _cTipo == "D"
			_xConteudo := AllTrim(DtoC(_xConteudo))
		ElseIf _cTipo == "L"
			_xConteudo := AllTrim(_xConteudo)
			If _xConteudo == "true" .Or. _xConteudo == "1"
				_xConteudo := .T.
			Else	
				_xConteudo := .F.
			Endif 
		Endif 	 
		Aadd( _aGrava, {_aStruct[_nPos,2]	, _xConteudo	, Nil, _aStruct[_nPos,4]} )         
	Next 
	//organizo 
	_aGrava := aSort(_aGrava,,,{|x,y| x[4] < y[4]})
	For _nPos := 1 To Len(_aGrava)
		Aadd(_aSEDMod, {_aGrava[_nPos,1], _aGrava[_nPos,2], _aGrava[_nPos,3]})
	Next

End Sequence

Return _lRet


/*/{Protheus.doc} ValidOJson
Valida os dados do oJson
@author DAC - Denilso
@since 
@version undefined
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ValidOJson(_oJson, _cTipo)
Local _lRet		:= .T.
Local _aMens 	:= {}
 	//Tem a funcao de validar os itens obrigat?rios neste caso o vabe?alho ZWSRFUN.PRW
	_aMens := U_ZVLDOBRJ(_oJson, _aRetMsg, /*_lItem*/, /*_lTodos*/)
	If Len(_aMens) > 0
	  	_aMsgRet 	:= _aMens
		_lRet		:= .F.	
	Endif
Return _lRet



/*/{Protheus.doc} ZRESTSEDMsg
//Carrega Numero do Erro para retorno
@author 	DAC - Denilso
@since 		12/11/2021
@version 	undefined
@param 		
@type function
/*/
Static Function ZRESTSEDMsg()
Local _aRet := {}
Begin Sequence
	//			Nr Ret	Tags Json			Item	Obrig	Descri??o	
	Aadd(_aRet, {100,	"ok"				, .F.	, .F., 	"Processo realizado com sucesso"})

	Aadd(_aRet, {200,	"empresa"			, .F.	, .F., 	"Empresa nao informada"})
	Aadd(_aRet, {201,	"filial"			, .F.	, .F., 	"Filial nao informada"})
	Aadd(_aRet, {203,	"ambiente"			, .F.	, .F., 	"Nao foi possivel acessar ambiente"})
	Aadd(_aRet, {204,	"responsavel"		, .F.	, .F., 	"Não Autorizado"})
	Aadd(_aRet, {205,	"jsonerro"			, .F.	, .F., 	"Json enviado com formato invalido"})

	Aadd(_aRet, {250,	"ccodnatfin"		, .F.	, .T., 	"Problemas com codigo de natureza de finaceiro"})
	Aadd(_aRet, {252,	"cdescnatfin"		, .F.	, .T., 	"Problemas na descricao natureza financeira"})
	Aadd(_aRet, {253,	"ctiponatfin"		, .F.	, .T., 	"Problemas tipo natureza financeira"})
	Aadd(_aRet, {254,	"cpainatfin"		, .F.	, .F., 	"Problemas codigo Pai natureza financeira"})
	Aadd(_aRet, {255,	"ccondnatfin"		, .F.	, .T., 	"Problemas condicao natureza financeira"})
	Aadd(_aRet, {256,	"cmovbconatfin"		, .F.	, .T., 	"Problemas permissao movimento Bco"})
	Aadd(_aRet, {257,	"caluguelnatfin"	, .F.	, .F., 	"Problemas multas / juros natureza financeira"})
	Aadd(_aRet, {258,	"ccalcirfnatfin"	, .F.	, .T., 	"Problemas indicacao calcula IRRF "})
	Aadd(_aRet, {259,	"ccalcissnatfin"	, .F.	, .T., 	"Problemas indicacao calcula ISS"})
	Aadd(_aRet, {260,	"nperirfnatfin"		, .F.	, .F., 	"Problemas Porcentual IRRF"})
	Aadd(_aRet, {261,	"ccalcinsnatfin"	, .F.	, .T., 	"Problemas indicacao calcula INSS"})
	Aadd(_aRet, {262,	"nperinsnatfin"		, .F.	, .F., 	"Problemas Porcentual INSS"})
	Aadd(_aRet, {263,	"ccalccslnatfin"	, .F.	, .T., 	"Problemas indicacao calcula CSL"})
	Aadd(_aRet, {264,	"ccalccofnatfin"	, .F.	, .T., 	"Problemas indicacao calcula COFINS"})
	Aadd(_aRet, {265,	"ccalcpisnatfin"	, .F.	, .T., 	"Problemas indicacao calcula PIS"})
	Aadd(_aRet, {266,	"npercslnatfin"		, .F.	, .F., 	"Problemas Porcentual CSL"})
	Aadd(_aRet, {267,	"npercofnatfin"		, .F.	, .F., 	"Problemas Porcentual COFINS"})
	Aadd(_aRet, {268,	"nperpisnatfin"		, .F.	, .F., 	"Problemas Porcentual PIS"})
	Aadd(_aRet, {269,	"cdedpisnatfin"		, .F.	, .T., 	"Problemas PIS Obrigatorio"})
	Aadd(_aRet, {270,	"cdedcofnatfin"		, .F.	, .T., 	"Problemas COFINS Obrigatorio"})
	Aadd(_aRet, {271,	"nbaseinsnatfin"	, .F.	, .F., 	"Problemas base INSS"})
	Aadd(_aRet, {272,	"cdeduzinsnatfin"	, .F.	, .T., 	"Problemas deducao INSS"})
	Aadd(_aRet, {273,	"nbaseirfnatfin"	, .F.	, .F., 	"Problemas base IRRF"})
	Aadd(_aRet, {274,	"nbasecofnatfin"	, .F.	, .F., 	"Problemas base COFINS"})
	Aadd(_aRet, {275,	"nbasepisnatfin"	, .F.	, .F., 	"Problemas base PIS"})
	Aadd(_aRet, {276,	"ccstcofnatfin"		, .F.	, .F., 	"Problemas CST COFINS"})
	Aadd(_aRet, {277,	"cstpisnatfin"		, .F.	, .F., 	"Problemas CST PIS"})
	Aadd(_aRet, {278,	"ctpregnatfin"		, .F.	, .F., 	"Problemas Tipo de Regime"})
	Aadd(_aRet, {279,	"crecirfnatfin"		, .F.	, .F., 	"Problemas Recolhe IRRF"})
	Aadd(_aRet, {280,	"ccodretnatfin"		, .F.	, .F., 	"Problemas codigo de retencao"})
	Aadd(_aRet, {281,	"ccdrecslnatfin"	, .F.	, .F., 	"Problemas cod.rec.CSLL"})
	Aadd(_aRet, {282,	"ccontanatfin"		, .F.	, .F., 	"Problemas Conta Contabil"})
	Aadd(_aRet, {283,	"cmsblqnatfin"		, .F.	, .F., 	"Problemas Registro Bloqueado"})
	Aadd(_aRet, {284,	"tpopcadnatfin"		, .F.	, .T., 	"Tipo operacao invalida para natureza financeira, somente 1-Inclusao;2=Alteracao;3=Exclusao"})


	Aadd(_aRet, {600,	"errorexec"			, .F.	, .F., 	"Problemas com ExecAuto"})

	Aadd(_aRet, {999,	"erropad"			, .F.	, .T., 	"Problemas nao identificados"})
End Sequence
Return _aRet



/*/{Protheus.doc} ZRESTSEDStru
//Carrega Numero do Erro para retorno
@author 	DAC - Denilso
@since 		12/11/2021
@version 	undefined
@param 		
@type function
/*/
Static Function ZRESTSEDStru()
Local _aStruct 										As Array
Local _nPos											As Numeric

	//oRGANIZER POR DICIONARIO
	SX3->(DbSetOrder(2))  //CAMPO
	_aStruct:= {}
	//					Tag Json				CAMPO			//Tipo 0 - Não Implementar para execauto 1 - Campo do Json execauto; 2 - Funcionalidade; execauto 
	AAdd(_aStruct, { 	FWXFilial("SED")    , "ED_FILIAL"  ,	"2"	  , "" })
	AAdd(_aStruct, { 	"ccodnatfin"		, "ED_CODIGO"  ,	"1"	  , "" })
	AAdd(_aStruct, { 	"cdescnatfin"		, "ED_DESCRIC" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ctiponatfin"		, "ED_TIPO"    ,	"1"	  , "" })
	AAdd(_aStruct, { 	"cpainatfin"		, "ED_PAI"     ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccondnatfin"		, "ED_COND"    ,	"1"	  , "" })
	AAdd(_aStruct, { 	"cmovbconatfin"		, "ED_MOVBCO"  ,	"1"	  , "" })
	AAdd(_aStruct, { 	"caluguelnatfin"	, "ED_ALUGUEL" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccalcirfnatfin"	, "ED_CALCIRF" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccalcissnatfin"	, "ED_CALCISS" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"nperirfnatfin"		, "ED_PERCIRF" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccalcinsnatfin"	, "ED_CALCINS" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"nperinsnatfin"		, "ED_PERCINS" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccalccslnatfin"	, "ED_CALCCSL" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccalccofnatfin"	, "ED_CALCCOF" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccalcpisnatfin"	, "ED_CALCPIS" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"npercslnatfin"		, "ED_PERCCSL" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"npercofnatfin"		, "ED_PERCCOF" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"nperpisnatfin"		, "ED_PERCPIS" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"cdedpisnatfin"		, "ED_DEDPIS"  ,	"1"	  , "" })
	AAdd(_aStruct, { 	"cdedcofnatfin"		, "ED_DEDCOF"  ,	"1"	  , "" })
	AAdd(_aStruct, { 	"nbaseinsnatfin"	, "ED_BASEINS" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"cdeduzinsnatfin"	, "ED_DEDINSS" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"nbaseirfnatfin"	, "ED_BASEIRF" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"nbasecofnatfin"	, "ED_BASECOF" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"nbasepisnatfin"	, "ED_BASEPIS" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccstcofnatfin"		, "ED_CSTCOF"  ,	"1"	  , "" })
	AAdd(_aStruct, { 	"cstpisnatfin"		, "ED_CSTPIS"  ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ctpregnatfin"		, "ED_TPREG"   ,	"1"	  , "" })
	AAdd(_aStruct, { 	"crecirfnatfin"		, "ED_RECIRRF" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccodretnatfin"		, "ED_CODRET"  ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ccdrecslnatfin"	, "ED_CDRECSL" ,	"1"	  , "" })
	AAdd(_aStruct, { 	"ctiponatfin"		, "ED_XTIPO"   ,	"1"	  , "" })
	AAdd(_aStruct, { 	"cmsblqnatfin"		, "ED_MSBLQL"  ,	"1"	  , "" })
	AAdd(_aStruct, { 	"tpopcadnatfin"		,   			,	"0"	  , "" })	
	//preencher a ordem
	For _nPos := 1 To Len(_aStruct)
		_aStruct[_nPos,4] := ZRESTSEDOrd(_aStruct, _nPos)
	Next _nPos

Return _aStruct


/*/{Protheus.doc} ZRESTSEDOrd
//retorna a posição no dicionario caso esteja cadastrado SX3, sempre pegando o ultimo registro e ou parametro informado
@author 	DAC - Denilso
@since 		12/11/2021
@version 	undefined
@param 		
@type function
/*/
Static Function ZRESTSEDOrd( _aStruct, _nPos )
Local _cOrd 									As Character

Default _aStruct 	:= {}
Default _nPos 		:= Len(_aStruct)

Begin Sequence	
	_cOrd := 'ZZ'
	If _nPos == 0 .Or. _aStruct[_nPos,3] == "0"
		Break
	Endif
	If SX3->(DbSeek(_aStruct[_nPos,2])) 
		_cOrd := SX3->X3_ORDEM
	Endif 	
End Sequence
Return _cOrd


//Gerar Json para retorno Get
Static Function ZRESTSEDGet( _aStruct)
Local _nPos 							As Numeric			
Local _nPosCpo							As Numeric
Local _aRet 							As Array

	_aRet := {}
	DbSelectArea("SED")
	For _nPos := 1 To Len(_aStruct)
		If Empty(_aStruct[_nPos,1]) .Or. _aStruct[_nPos,3] <> "1"
			Loop
		Endif
		_nPosCpo := FieldPos(_aStruct[_nPos,2])
		If _nPosCpo > 0 
			Aadd( _aRet, { _aStruct[_nPos,1], SED->(FieldGet(_nPosCpo))})
		Endif
	Next 
                    
Return _aRet 




/*
Json

{
	"ccodnatfin": "Z101",
	"cdescnatfin": "RECEITA FOR PLAN - VF",
	"ctiponatfin": "2",
	"cpainatfin": "11",
	"ccondnatfin": "R",
	"cmovbconatfin": "1",
	"caluguelnatfin": "2",
	"ccalcirfnatfin": "N",
	"ccalcissnatfin": "N",
	"nperirfnatfin": 0,
	"ccalcinsnatfin": "N",
	"nperinsnatfin": 0,
	"ccalccslnatfin": "N",
	"ccalccofnatfin": "N",
	"ccalcpisnatfin": "N",
	"npercslnatfin": 0,
	"npercofnatfin": 0,
	"nperpisnatfin": 0,
	"cdedpisnatfin": "2",
	"cdedcofnatfin": "2",
	"nbaseinsnatfin": 0,
	"cdeduzinsnatfin": "1",
	"nbaseirfnatfin": 0,
	"nbasecofnatfin": 0,
	"nbasepisnatfin": 0,
	"ccstcofnatfin": " ",
	"cstpisnatfin": " ",
	"ctpregnatfin": "1",
	"crecirfnatfin": "3",
	"ccodretnatfin": "",
	"ccdrecslnatfin": "          ",
	"ccontanatfin": "",
	"ctiponatfin": "VF",
	"cmsblqnatfin": "2"
}
*/
