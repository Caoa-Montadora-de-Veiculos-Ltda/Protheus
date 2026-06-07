#INCLUDE "TOTVS.CH"
#INCLUDE "RESTFUL.CH"
#Include "PROTHEUS.CH"
#INCLUDE "TopConn.ch"
#INCLUDE "MSGRAPHI.CH"
#Include "FWMVCDEF.CH"

/*/{Protheus.doc} ZJSTABDI
@description Serviço de integração Tabela dinamica
@author 	DAC 
@since 		05/06/2026
@version 	undefined
@param		nao utilizado
@type 		User Function
@client   	CAOA 
@return   	_aMsg - Array com retorno Json c?digo e ocorrencia
@project 	GAP627  API Fornecedores Fluig
			https://tdn.totvs.com/display/tec/DecodeUTF8
			https://jsonformatter.curiousconcept.com/  VERIFICAR SE JSON ESTA CORRETO
			https://jsonlint.com/?code=   //VALIDAR JSON
            https://jsoneditoronline.org/#left=local.sowavu  //estrutura do json
			https://tdn.totvs.com/display/public/framework/Configurar+Embedded+Audit+Trail  Audit Trail
			
/*/

Function U_ZJSTABDI( _oJson, _cEmpFil, _nOpc, _cResp,  _aRet )
Local _aMsg				:= {}									As Array
Local _cMsg				:= ""									As Character
//Local cMethod 			:= self:GetMethod()						As Character	

Private _aRetMsg 		:= ZJSTABDIMsg()   						As Array			//Carregar tabela com erros
Private _aMsgRet 		:= {}									As Array			//carregar msg de errp

Default _oJson 			:= ""
Default _cEmpFil 		:= ""
Default _nOpc 			:= 0
Default _cResp	 		:= ""

Begin Sequence
	_cMsg := "ZJSTABDI -  REST - Inicio "+DtoC(Date())+" as "+Time()
	U_ZGenConOut( _cMsg, "ZJSTABDI")
	_aMsgRet 	:= {}
	//valida json recebido, no caso de consulta não tera json
	If Valtype(_oJson) <> "J"
		U_ZRETMsgJson("jsonerro","formato do json enviado esta invalido ou vazio")
        Break
	Endif 

    If ZJSTABDIIni( @_oJson, _cEmpFil, _nOpc, _cResp, @_aRet )
		U_ZRETMsgJson("ok", "Atualizacao realizada com Sucesso !")
		_aMsg := U_ZSetMsgJson()
	Else
		_aMsg := U_ZSetMsgJson()
	Endif
End Sequence

IF Len(_aMsg) == 0 		//Prevens?o for?ar o envia da mensagem para o REST
	_aMsg := U_ZSetMsgJson()
EndIf
_cMsg := "ZJSTABDI - REST - Final "+DtoC(Date())+" as "+Time()
U_ZGenConOut( _cMsg, "ZJSTABDI")
Return _aMsg


/*/{Protheus.doc} ZJSTABDIIni
Recebe 		Json CLIENTE POST 
@author 	DAC
@since 		05/06/2026
@version 	undefined
@param 		oJson
@type 		function
@ Obs		Os paremetros de token, empresa e filial ser?o enviados no cabe?alho reader Json
/*/
Static Function ZJSTABDIIni( _oJson, _cEmpFil, _nOpc, _cResp, _aRet )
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
	//processa json
	_lRet := ZJSTABDIPrc(_oJson, _cEmpresa, _cFilAtu, _nOpc, _cResp, @_aRet)
End Sequence
Return _lRet



/*/{Protheus.doc} ZJSTABDIPrc
Gravar dados do oJson no Cliente
@author DAC - Denilso
@since 
@version undefined
@param 
@type function
/*/
Static Function ZJSTABDIPrc(_oJson, _cEmpresa, _cFilAtu, _nOpc,  _cResp, _aRet)
Local _lRet 		:= .F.												As Logical
Local _aStruct		:= {}												As Array
Local _cTabela															As Character
Local _oStruct															As Object

Begin Sequence 
	//Executar validaçao de dados obrigatorios json, para consulta não validar
	_cTabela := Upper(_oJson["referencia"])
	// Carrega a estrutura do dicionário da tabela em memória (SX3)
	_oStruct := FWFormModelStruct():New()
    _oStruct := FWFormStruct(1, _cTabela)	
	//nao validar para consulta
	If _nOpc <> 2 .And. ! ValidOJson(@_oJson, _cTabela, _oStruct)
		Break
	EndIf

	//Funcao para retorno de c?digos, verificar se existem pais estado e municipio, indiferente do cliente ser ou nao cadastrdos estas informa??es tem que estar fornecidas corretamente
	If !ZJSTABDIVld(_oJson, _nOpc, _cTabela)
		Break
	Endif
	// Retorna a estrutura lida do SX3 da tabela
	_aStruct 	:= _oStruct:GetFields() 		
	//Quando for Get retornar os campos diretamente
	If _nOpc == 2
		_aRet 	:= ZJSTABDIGet( _cTabela, _aStruct)
		_lRet 	:= .T.
		Break
	Endif 

	If 	ZJSTABDIMvc(_oJson, _cTabela, _oStruct, _nOpc)
		_lRet := .T.
	Endif
End Sequence
Return _lRet


/*/{Protheus.doc} ZJSTABDIVld
//Carrega Numero do Erro para retorno
@author DAC - Denilso 
@since 05/06/2026
@version undefined
@param _aMsg, array, descricao
@type function
/*/
Static Function ZJSTABDIVld(_oJson, _nOpc, _cTabela)
Local _cAliasPesq   	:= GetNextAlias()					As Character
Local _lRet 			:= .F.								As Logical
Local _cQuery												As Character
Local _cWhere												As Character

Begin Sequence 
	//Carregar dados referente ao where relacionados a chave no indice 01
	_cWhere 	:=	ZJSTABDIWhere( _oJson, _nOpc, _cTabela ) 

	_cQuery := " SELECT R_E_C_N_O_ AS NREGTAB "  			+ CRLF
	_cQuery += " FROM "+RetSQLName(_cTabela) 				+ CRLF
	_cQuery += " WHERE D_E_L_E_T_=' ' "						+ CRLF
	_cQuery += "	"+_cWhere
	
	TcQuery _cQuery new alias (_cAliasPesq)
	(_cAliasPesq)->(Dbgotop())
	//validacao verificando se foi enviado json
	If (_cAliasPesq)->(Eof()) .And. (_cAliasPesq)->NREGTAB == 0 .And. _nOpc <> 3
		 U_ZRETMsgJson("tpopcadnatfin","Tipo operacao invalida para natureza financeira, registro nao localizado")
		Break
	ElseIf (_cAliasPesq)->(!Eof()) .And. _nOpc == 3 
		 U_ZRETMsgJson("tpopcadnatfin","Tipo operacao inclusao invalida para natureza financeira, registro ja existente")
		Break
	ElseIf (_cAliasPesq)->(!Eof()) .And. _nOpc <> 3 
		(_cTabela)->(DbGoto((_cAliasPesq)->NREGTAB))   //posicionar registro localizado
	Endif
	_lRet := .T.
End Sequence 

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _lRet



/*/{Protheus.doc} ZJSTABDIWhere
Montar where a partir da chave
@author DAC - Denilso 
@since 05/06/2026
@version undefined
@param _aMsg, array, descricao
@type function
/*/
Static Function ZJSTABDIWhere( _oJson, _nOpc, _cTabela )
Local _cWhere 		:= ""																As Character															
Local _cTab 		:= If(SubsTr(_cTabela,1,1)=="S", SubsTr(_cTabela,2,2), _cTabela )	As Character
Local _cTpCpo																			As Character

Local _nPos 																			As Numeric
Local _nPosCpo																			As Numeric

Local _aCampos																			As Array

Local _oJsCampos 																		As Object

Begin Sequence 
	DbSelectare(_cTabela)
	// Retorna um Array com os nomes de todas as chaves presentes no JSON
	_oJsCampos 	:= _oJson["chave"]
	_aCampos 	:= _oJsCampos[1]:GetNames()
    // Varre a lista de campos que vieram no JSON
	If Len(_aCampos) == 0
		U_ZRETMsgJson("jsonerro","Tag(s) obrigatoria(s) no no ( Chave).")
		Break
	Endif 
	//incluo primeiramente a filial
	_cCampo	:= " AND "+_cTab+"_FILIAL = '"+FwxFilial(_cTabela)+"' "
	_cWhere += _cCampo   
	_aChave := _aCampos[1]
    For _nPos := 1 To Len(_aCampos)
        _cChave 	:= _aCampos[_nPos]       // Ex: "codigo", "nome", "endereco"...
        _xValor 	:= _oJsCampos[1][_aCampos[_nPos]]     // Pega o valor correspondente de forma dinâmica
		_cCampo 	:= Upper(_cTab+"_"+_cChave)
		_nPosCpo 	:= (_cTabela)->(FielDPos(_cCampo)) 
		_cTpCpo 	:= TamSx3(_cCampo)[3]
		//	If Right(_cCampo, 6) == "_FILIAL"
		//Tem que existir no dicionario
		If _nPosCpo > 0 .And. !Empty(_xValor)
			_cWhere += " AND "
			If ValType(_cTpCpo) <> "N"
				_xValor := "'"+_xValor+"'"
			Endif 
			_cWhere += _cCampo +" = "+_xValor+" "  
		Endif	
    Next _nPos
End Sequence 
Return _cWhere



/*/{Protheus.doc} ValidOJson
Valida os dados do oJson
@author DAC - Denilso
@since 
@version undefined
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ValidOJson(_oJson, _cTabela, _oStruct)
Local _lRet			:= .F.									As Logical
Local _aRetErro		:= {}									As Array
Local _cMsg													As Character	
Local _nPos													As Numeric

Begin Sequence  
	//_oStruct:GetFields()
    // Valida se a tabela foi informada e existe no Protheus
    If Empty(_cTabela) 
		U_ZRETMsgJson("referencia","Nao localizada referencia "+_cTabela+" nao foi possivel montar estruturas")
		Break	
    EndIf
 	//Tem a funcao de validar os itens obrigat?rios neste caso o vabe?alho ZWSRFUN.PRW
	//_aMens := U_ZVLDOBRJ(_oJson, _aRetMsg, /*_lItem*/, /*_lTodos*/)
	_aRetErro := U_ZVldOCJS( _oStruct, _oJson["dados"])
	If Len(_aRetErro) > 0
		_cMsg := ""
		For _nPos := 1 To Len(_aRetErro)
			_cMsg +=  _aRetErro[_nPos]
			If _nPos < Len(_aRetErro)  
				_cMsg += ","
			Endif 
		Next _nPos
		U_ZRETMsgJson("obrigatorio","Tag(s) obrigatoria(s) " + _cMsg + " nao foi enviado ou esta vazio.")
		Break
	Endif 
	_lRet := .T.
End Sequence
Return _lRet


//
/*/{Protheus.doc} ZJSTABDIGet
Gerar Json para retorno Get
@author DAC - Denilso
@since  06/06/2026
@version undefined
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ZJSTABDIGet( _cTabela, _aStruct)
Local _nPos 							As Numeric			
Local _nPosCpo							As Numeric
Local _aRet 							As Array
	_aRet := {}
	DbSelectArea(_cTabela)
	For _nPos := 1 To Len(_aStruct)
		//Quando não for obrigatorio
		If !_aStruct[_nPos,10] 
			Loop
		Endif
		_nPosCpo := FieldPos(_aStruct[_nPos,3])
		If _nPosCpo > 0 
			Aadd( _aRet, { _aStruct[_nPos,3], (_cTabela)->(FieldGet(_nPosCpo))})
		Endif
	Next 
Return _aRet 



/*/{Protheus.doc} ZJSTABDIMvc
Centraliza a engine de gravação/validação do MVC do Protheus@author DAC - Denilso
@author DAC - Denilso
@since  06/06/2026
@version undefined
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ZJSTABDIMvc(_oJson, _cTabela, _oStruct, _nOpcao)
//Local oStruct       := FWFormModelStruct(1, _cTabela)
Local _oModel        := FWFormModel():New("API_DINAMICA")		As Object
Local _oJsCampos												As Object

Local _aCampos       											As Array
Local _aErroMVC													As Array

Local _cChave 													As Character
Local _cCampo 													As Character
Local _cTpCpo 													As Character											

Local _nPos          											As Numeric
Local _nPosCpo													As Numeric

Local _xValor 													As undefined

Begin Sequence
    INCLUI := .F.
    ALTERA := .F.
	DELETE := .T.
 	If _nOpc == 3	
     	INCLUI :=.T.
 	ElseIf _nOpc == 4	
     	ALTERA :=.T.
 	ElseIf _nOpc == 5	
		DELETE := .T.
	Endif 
	//Caregar model
    _oModel:AddFields(_cTabela, , _oStruct)
    _oModel:SetOperation(_nOpcao)
    _oModel:Activate()

	//_aStruct 	:= _oStruct:GetFields() 		// Retorna a estrutura lida do SX3

	// Retorna um Array com os nomes de todas as chaves presentes no JSON
	_oJsCampos 	:= _oJson["dados"]
	_aCampos 	:= _oJsCampos[1]:GetNames()
    // Varre a lista de campos que vieram no JSON
	If Len(_aCampos) == 0
		U_ZRETMsgJson("jsonerro","Tag(s) obrigatoria(s) no no ( Chave).")
		Break
	Endif 

    // Se for inclusão ou alteração, alimenta os campos recebidos no JSON
    If nOpcao == 3 .Or. nOpcao == 4
		_aChave := _aCampos[1]
    	For _nPos := 1 To Len(_aCampos)
    	    _cChave 	:= _aCampos[_nPos]       // Ex: "codigo", "nome", "endereco"...
    	    _xValor 	:= _oJsCampos[1][_aCampos[_nPos]]     // Pega o valor correspondente de forma dinâmica
			_cCampo 	:= Upper(_cTab+"_"+_cChave)
			_nPosCpo 	:= (_cTabela)->(FielDPos(_cCampo)) 
			_cTpCpo 	:= TamSx3(_cCampo)[3]
    	    if oStruct:GetFieldOrder(_cCampo) > 0
    	        _oModel:SetValue(_cTabela, _cCampo, _xValor)
    	    EndIf
    	Next _nPos
	Endif 	

    // Valida as regras de negócio do Protheus (X3_VALID, Obrigatoriedade, etc)
    If _oModel:VldData()
        _oModel:CommitData()
        _lRet := .T.
    Else
        _aErroMVC := oModel:GetErrorMessage()
		U_ZRETMsgJson("errorexec","Erro validacao Protheus. "+ _aErroMVC[5] )
    EndIf
End Sequence 	
_oModel:DeActivate()
_FreeObj(oModel)
Return _lRet


/*/{Protheus.doc} ZJSTABDIMsg
//Carrega Numero do Erro para retorno
@author 	DAC - Denilso
@since 		12/11/2021
@version 	undefined
@param 		
@type function
/*/
Static Function ZJSTABDIMsg()
Local _aRet := {}
Begin Sequence
	//			Nr Ret	Tags Json			Item	Obrig	descricao	
	Aadd(_aRet, {100,	"ok"				, .F.	, .F., 	"Processo realizado com sucesso"})

	Aadd(_aRet, {400,	"empresa"			, .F.	, .F., 	"Empresa nao informada"})
	Aadd(_aRet, {401,	"filial"			, .F.	, .F., 	"Filial nao informada"})
	Aadd(_aRet, {402,	"ambiente"			, .F.	, .F., 	"Nao foi possivel acessar ambiente"})
	Aadd(_aRet, {403,	"responsavel"		, .F.	, .F., 	"Não Autorizado"})
	Aadd(_aRet, {404,	"jsonerro"			, .F.	, .F., 	"Json enviado com formato invalido"})
	Aadd(_aRet, {405,	"referencia"		, .F.	, .F., 	"Referencia invalida"})
	Aadd(_aRet, {406,	"obrigatorio"		, .F.	, .F., 	"Referencia invalida"})
	Aadd(_aRet, {407,	"errorexec"			, .F.	, .F., 	"Problemas com gravacao de ddos"})

	//Aadd(_aRet, {600,	"errorexec"			, .F.	, .F., 	"Problemas com ExecAuto"})

	Aadd(_aRet, {999,	"erropad"			, .F.	, .T., 	"Problemas nao identificados"})
End Sequence
Return _aRet



/*
Json
{
   "referencia":"SA2",
   "chave":[
      {
         "cod":"000001",
         "lojs":"01",
         "cgc":""
      }
   ],
   "dados":[
      {
         "cod":"000001",
         "lojs":"01",
         "cgc":"99999999999",
         "nome":"TESTE DE FORNECEDOR",
         "end":"RUA 1,300",
         "bairro":"CENTRO",
         "nunicipio:":"SAO PAULO",
         "UF":"SP"
      }
   ]
}
*/
