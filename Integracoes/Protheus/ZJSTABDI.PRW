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

Static _oJsonRet  As Object

Function U_ZJSTABDI( _oJson, _cEmpFil, _nOpc, _cResp )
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

    If ZJSTABDIIni( @_oJson, _cEmpFil, _nOpc, _cResp )
		U_ZRETMsgJson("ok", "Atualizacao realizada com Sucesso !", _oJsonRet)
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
Static Function ZJSTABDIIni( _oJson, _cEmpFil, _nOpc, _cResp ) As Logical
Local _lRet			:= .F.														As Logical
Local _cEmpresa     															As Character
Local _cFilAtu      															As Character
Local _nPos																		As Numeric
Local _cCodTabPad   := AllTrim(SuperGetMv("CAOA_TJS01", .F., "GERAL"))			As CharacTer
Local _cCodTabJS   	:= ""														As CharacTer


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
		If !Empty(SA2->A2_XCODJSO)
			_cCodTabJS := ""
		Endif 
	Endif 	
	If Empty(_cCodTabJS)
		_cCodTabJS	:= _cCodTabPad
	Endif	

	//processa json
	_lRet := ZJSTABDIPrc(_oJson, _cEmpresa, _cFilAtu, _nOpc, _cResp, _cCodTabPad)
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
Static Function ZJSTABDIPrc(_oJson, _cEmpresa, _cFilAtu, _nOpc,  _cResp, _cCodTabPad)  As Logical
Local _lRet 		:= .F.												As Logical
Local _aStruRelac														As Array
Local _aRegTab 															As Array
Local _cTabela															As Character

Begin Sequence 
	//Executar validaçao de dados obrigatorios json, para consulta não validar
	_cTabela := Upper(_oJson["referencia"])
	//Traz a Estrutura cadastrada na tabela de relacionamento
	_aStruRelac := ZJSTABDIRelac(_cTabela, _cCodTabPad)
	If Len(_aStruRelac) == 0
		 U_ZRETMsgJson("referencia","Não localizado relacionamento codigo "+_cCodTabPad+" tabela "+_cTabela)
		Break
	Endif 

	//nao validar para consulta
	If _nOpc <> 2 .And. ! ValidOJson(@_oJson, _cTabela, _aStruRelac)
		Break
	EndIf

	//Funcao para retorno de codigos, verificar se existem pais estado e municipio, indiferente do cliente ser ou nao cadastrdos estas informa??es tem que estar fornecidas corretamente
	_aRegTab := ZJSTABDIVld(_oJson, _nOpc, _cTabela, _cCodTabPad, @_aStruRelac)
	If Len(_aRegTab) == 0 
		Break
	Endif
	//Deixo posicionado na 1 parte
	(_cTabela)->(DbGoto(_aRegTab[1]))

	//Quando for Get retornar os campos diretamente
	If _nOpc == 2
		_lRet 	:= ZJSTABDIGet( _cTabela, _aStruRelac, _aRegTab)
		Break
	Endif 

	If 	ZJSTABDIMvc(_oJson, _cTabela, _nOpc, _aStruRelac)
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
Static Function ZJSTABDIVld(_oJson, _nOpc, _cTabela, _cCodTabPad, _aStruRelac)
Local _nTolera			:= 20								As Numeric
Local _cAliasPesq   	:= GetNextAlias()					As Character
Local _cQuery												As Character
Local _cWhere												As Character
Local _aRegTab												As Array

Begin Sequence 
	_aRegTab	:= {}
	//Carregar dados referente ao where relacionados a chave no indice 01
	_cWhere 	:=	ZJSTABDIWhere( _oJson, _nOpc, _cTabela, _aStruRelac ) 
	If Empty(_cWhere)
		Break
	Endif 
	_cQuery := " SELECT R_E_C_N_O_ AS NREGTAB "  			+ CRLF
    _cQuery += " , COUNT(*) OVER() AS NTOTREG "				+ CRLF
	_cQuery += " FROM "+RetSQLName(_cTabela) 				+ CRLF
	_cQuery += " WHERE D_E_L_E_T_=' ' "						+ CRLF
	_cQuery += "	"+_cWhere
	TcQuery _cQuery new alias (_cAliasPesq)
	(_cAliasPesq)->(Dbgotop())
	//validacao verificando se foi enviado json
	If (_cAliasPesq)->(Eof()) .And. (_cAliasPesq)->NREGTAB == 0 .And. _nOpc <> 3
		 U_ZRETMsgJson("referencia","Tipo operacao invalida, registro nao localizado")
		Break
	ElseIf (_cAliasPesq)->(!Eof()) .And. _nOpc == 3 
		 U_ZRETMsgJson("referencia","Tipo operacao inclusao invalida, registro ja existente")
		Break
	ElseIf (_cAliasPesq)->(!Eof()) .And. _nOpc <> 3 
		(_cTabela)->(DbGoto((_cAliasPesq)->NREGTAB))   //posicionar registro localizado
	Endif
	If (_cAliasPesq)->NTOTREG > _nTolera 
		 U_ZRETMsgJson("referencia","Retorno de varias linhas, problema com o limite.")
		Break
	Endif 
	//Quaando for inclusõ
	If _nOpc == 3
		AAdd(_aRegTab, 0)   //quando for inclusão gravo 0
		Break
	Endif 
	(_cAliasPesq)->(DbGotop())
	While (_cAliasPesq)->(!Eof())
		AAdd(_aRegTab, (_cAliasPesq)->NREGTAB)   //quando for inclusão gravo 0
		(_cAliasPesq)->(DbSkip())
	EndDo
End Sequence 

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return _aRegTab


/*/{Protheus.doc} ZJSTABDIWhere
Montar where a partir da chave
@author DAC - Denilso 
@since 05/06/2026
@version undefined
@param _aMsg, array, descricao
@type function
/*/
Static Function ZJSTABDIWhere( _oJson, _nOpc, _cTabela, _aStruRelac )
Local _cWhere 		:= ""																As Character															
Local _cTab 		:= If(SubsTr(_cTabela,1,1)=="S", SubsTr(_cTabela,2,2), _cTabela )	As Character
Local _cTpCpo																			As Character
Local _cMens 																			As Character

Local _nPos 																			As Numeric
Local _nPosCpo																			As Numeric

Local _aCampos																			As Array
Local _aErro		:= {}																As Array 

Local _oJsCampos 																		As Object
Local _xValor
Begin Sequence 
	DbSelectare(_cTabela)
	// Retorna um Array com os nomes de todas as chaves presentes no JSON
	_oJsCampos 	:= _oJson["chave"]
	_aCampos 	:= _oJsCampos:GetNames()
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
	    _nPosCpo    := ascan(_aStruRelac,{|x| AllTrim(x[4]) == AllTrim(_aCampos[_nPos]) })  //_aStruRelac [codigo, tabela, cposx3, cpojson]
		If _nPosCpo == 0
			Aadd(_aErro,AllTrim(_aCampos[_nPos]))
			Loop
		Endif 
        _cCampo 	:= AllTrim(_aStruRelac[_nPosCpo,3])       // Ex: "codigo", "nome", "endereco"...
        _xValor 	:= _oJsCampos[_aCampos[_nPos]]     // Pega o valor correspondente de forma dinâmica
		_nPosTipo 	:= (_cTabela)->(FielDPos(_cCampo)) 
		If _nPosTipo > 0  //valido para não dar erro
			_cTpCpo 	:= TamSx3(_cCampo)[3]
		Else
			_cTpCpo 	:= ""
		Endif 		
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

If Len(_aErro) > 0
	_cMens := ""
	For _nPos := 1 To Len(_aErro)
		_cMens += _aErro[_nPos] +If(_nPos < Len(_aErro),", ","")
	Next	
	U_ZRETMsgJson("jsonerro","Tag(s) "+_cMens+" não encontrada(s) ( Chave).")
	_cWhere := ""
Endif 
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
Static Function ValidOJson(_oJson, _cTabela, _aStruRelac)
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
	_aRetErro := U_ZVldOCJS( _aStruRelac, _oJson["dados"])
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


//Localizar a tabela relacionacionada co SX3 e Json retornando a Estrutura 
Static  Function ZJSTABDIRelac(_cTabela, _cCodTabPad)   As Array
Local _aRet := {}								As Array
Local _cAliasPesq  	:= GetNextAlias()			As CHARACTER

Begin Sequence
 	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	COALESCE(ZJS.R_E_C_N_O_, 0) AS NREGZJS
		FROM  	%Table:ZJS% ZJS
		WHERE 	ZJS.%notDel% 
			AND ZJS.ZJS_FILIAL 	= %xFilial:ZJS%
            AND ZJS.ZJS_CODIGO  = %Exp:_cCodTabPad% 
            AND ZJS.ZJS_REFER   = %Exp:_cTabela% 
	EndSql
    (_cAliasPesq)->(DbGoTop())
    While (_cAliasPesq)->(!Eof())
		ZJS->(DbGoto((_cAliasPesq)->NREGZJS))
		Aadd(_aRet, { 	ZJS->ZJS_CODIGO,; 
						ZJS->ZJS_REFER,; 
						ZJS->ZJS_CPOSX3,; 
						FwNoAccent(ZJS->ZJS_CPOJSO) })
        (_cAliasPesq)->(DbSkip())
    EndDo 

End Sequence 
Return _aRet 


/*/{Protheus.doc} ZJSTABDIGet
Gerar Json para retorno Get
@author DAC - Denilso
@since  06/06/2026
@version undefined
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ZJSTABDIGet( _cTabela, _aStruRelac, _aRegTab)
Local _nPos 								As Numeric			
Local _nPosCpo								As Numeric
Local _nCount 								As Numeric		
Local _nPosItem								As Numeric	
Local _aDados 								As Array
Local _xVar									As Variavel

Begin Sequence 
	//ordeno
	aSort( _aStruRelac , , , { |x,y| x[4] < y[4] } )
	DbSelectArea(_cTabela)
	(_cTabela)->(DbGotop())
	_aDados := {}
	
	If Len(_aRegTab) == 0  
		//adiciono retorno em branco
		Aadd(_aDados,JsonObject():new())
		Break	
	Endif

	//Verificar processamento caso tenha mais de um
	For _nCount := 1 To Len(_aRegTab)  
		If _aRegTab[_nCount] == 0
			Loop
		Endif
	 	(_cTabela)->(DbGoto(_aRegTab[_nCount]))
		Aadd(_aDados, JsonObject():new())
		_nPosItem 	:= Len(_aDados)
		For _nPos := 1 To Len(_aStruRelac)
			_nPosCpo := FieldPos(AllTrim(_aStruRelac[_nPos,3]))
			_xVar := (_cTabela)->(FieldGet(_nPosCpo))
			If ValType(_xVar)  == "L"
				If _xVar
					_xVar := "TRUE"
				Else 
					_xVar := "FALSE"
				Endif 
			ElseIf ValType(_xVar)  == "D"
				_xVar := DtoS(_xVar)
			ElseIf ValType(_xVar)  == "C"
				_xVar := AllTrim(_xVar)
			Endif 
			_aDados[_nPosItem][FwNoAccent(AllTrim(_aStruRelac[_nPos,4]))] := _xVar
		Next _nPos
	Next _nCount 	 
End Sequence 
_oJsonRet := JsonObject():new()
_oJsonRet["dados"]    := _aDados
Return .T.



/*/{Protheus.doc} ZJSTABDIMvc
Centraliza a engine de gravação/validação do MVC do Protheus@author DAC - Denilso
@author DAC - Denilso
@since  06/06/2026
@version undefined
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ZJSTABDIMvc(_oJson, _cTabela, _nOpcao, _aStruRelac)
Local _oModel        											As Object
Local _oJsCampos												As Object
Local _oStruct													As Object
Local _aCampos       											As Array
Local _aErroMVC													As Array
Local _cChave 													As Character
Local _cCampo 													As Character
Local _cTpCpo 													As Character	
Local _cMens													As CharacTer										
Local _nPos          											As Numeric
Local _nPosCpo													As Numeric
Local _lRet 	:= .F.											As Logical
Local _xValor 													As undefined

/*
// Blocos de código padrão exigidos na ordem exata pelo FWFormModel
Local bPre      := { |oMdl| .T. }               				 	// 2º Parâmetro: Pré-validação
Local bPost     := { |oMdl| .T. }               					// 3º Parâmetro: Pós-validação
Local bCommit   := { |oMdl| FWFormCommit(oMdl) } 					// 4º Parâmetro: Gravação (Commit)
Local bCancel   := { |oMdl| .T. }               					// 5º Parâmetro: Cancelamento
*/

Begin Sequence
    INCLUI := .F.
    ALTERA := .F.
	DELETE := .T.
 	If _nOpcao == 3	
     	INCLUI :=.T.
 	ElseIf _nOpcao == 4	
     	ALTERA :=.T.
 	ElseIf _nOpcao == 5	
		DELETE := .T.
	Endif 
	// Carrega a estrutura do dicionário da tabela em memória (SX3)
	_oStruct := FWFormModelStruct():New()
    _oStruct := FWFormStruct(1, _cTabela)	
	// Retorna a estrutura lida do SX3 da tabela
	_aStruct := _oStruct:GetFields() 		

	// Retorna um Array com os nomes de todas as chaves presentes no JSON
	_oJsCampos 	:= JsonObject():new()
	_oJsCampos 	:= _oJson["dados"]
	_aCampos 	:= _oJsCampos[1]:GetNames()
    // Varre a lista de campos que vieram no JSON
	If Len(_aCampos) == 0
		U_ZRETMsgJson("jsonerro","Tag(s) obrigatoria(s) no no ( Chave).")
		Break
	Endif 

    // Se for inclusão ou alteração, alimenta os campos recebidos no JSON
	_aCposGrv := {}
    If _nOpcao == 3 .Or. _nOpcao == 4
		_aChave := _aCampos[1]
    	For _nPos := 1 To Len(_aCampos)
    	    _cChave 	:= AllTrim(_aCampos[_nPos])       // Ex: "codigo", "nome", "endereco"...
    	    _xValor 	:= _oJsCampos[1][_aCampos[_nPos]]     // Pega o valor correspondente de forma dinâmica
			_nPosCpo    := ascan(_aStruRelac,{|x| AllTrim(x[4]) == _cChave })  //_aStruRelac [codigo, tabela, cposx3, cpojson]
			If _nPosCpo == 0
				Loop
			Endif 
			_cCampo := Upper(AllTrim(_aStruRelac[_nPosCpo,3]))
			_cTpCpo := TamSx3(_cCampo)[3]
			_xValor := RetValidCpo( _xValor, _cCampo)  //preparar varivel para gravacao
			//Atualizar campo no model
  	        //_oModel:SetValue(_cTabela, _cCampo, _xValor)
			AAdd(_aCposGrv, { _cCampo, _xValor, Nil })
    	Next _nPos
	Endif 	

	// 2. Instancia um novo modelo de dados genérico (Vazio)
	//_oModel := FWFormModel():New("ZDYN_MODEL", bPre, bPost, bCommit, bCancel)
    _oModel := MPFormModel():New("ZDYN_MODEL",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/) 

    // 3. Monta a estrutura do FormFields dinamicamente com base no dicionário da tabela (SX3)
    // Parâmetro 1 indica que a estrutura é para o MODEL (1)
    _oStruct := FWFormStruct(1, _cTabela)

    // Adiciona a estrutura ao modelo de dados criado
    _oModel:AddFields(_cTabela + "MASTER", /*cOwner*/, _oStruct)

    // Define a operação como Inclusão (MODEL_OPERATION_INSERT = 3)
    _oModel:SetOperation(_nOpcao)
    
    // Ativa o modelo carregado dinamicamente
    If !_oModel:Activate()
		U_ZRETMsgJson("errorexec","Problemas relacionados a base de destino.")
		Break
	Endif 
        
        // 4. Alimenta os campos mapeados no JSON
    For _nPos := 1 To Len(_aCposGrv)
        _cCampo := _aCposGrv[_nPos,1]
        _xValor := _aCposGrv[_nPos,2]
        
        // Atribui o valor diretamente ao ID do componente que criamos dinamicamente
        _oModel:SetValue(_cTabela + "MASTER", _cCampo, _xValor)
    Next _nPos

     // 5. Executa a validação e grava no banco de dados
    If !_oModel:VldData() .Or. !_oModel:CommitData()
		_aErroMVC 	:= _oModel:GetErrorMessage()		//_aErroMVC[6]
		_cMens		:= "Problemas com a atualizacao dos dados. "+AllTrim(_aErroMVC[6])
		U_ZRETMsgJson("errorexec", _cMens)
		Break
    EndIf
    // Desativa o modelo
    _oModel:DeActivate()
    _lRet := .T.
End Sequence 	
Return _lRet


//retornar campo
Static Function RetValidCpo( _xValor, _cCampo)
Local _cTpCpo 	:= TamSx3(_cCampo)[3]  		As CharacTer
Local _cTpCpoV	:= ValType(_xValor)			As CharacTer			
Local _xRet 	:= _xValor					As Character 

	If _cTpCpoV == "C" .And. _cTpCpo == "N"
		_xRet	:= Val(_xValor) 
	ElseIf _cTpCpoV == "C" .And. _cTpCpo == "D"
		_xRet	:= DtoS(_xValor) 
	ElseIf _cTpCpoV == "C" .And. _cTpCpo == "L" .And. AllTrim(_xValor) == "TRUE" 
		_xRet := .T.
	ElseIf _cTpCpoV == "C" .And. _cTpCpo == "L" .And. AllTrim(_xValor) == "FALSE" 
		_xRet := .F.
	Endif 
Return _xRet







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
	Aadd(_aRet, {406,	"obrigatorio"		, .F.	, .F., 	"Referencia Obrigatorio"})
	Aadd(_aRet, {407,	"errorexec"			, .F.	, .F., 	"Problemas com gravacao de dados"})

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
         "codigodofornecedor":"000001",
         "lojadofornecedor":"01",
         "cnpjcpfdocliente":""
      }
   ],
   "dados":[
      {
         "codigodofornecedor":"000001",
         "lojadofornecedor":"01",
         "cnpjcpfdocliente ":"99999999999",
         "nomeourazaosocial":"TESTE DE FORNECEDOR",
         "enderecodofornecedor":"RUA 1,300",
         "bairrodofornecedor":"CENTRO",
         "municipiodofornecedor":"SAO PAULO",
         "sigladafederacao":"SP",
				"codigodacontacontabil":""
      }
   ]
}*/
