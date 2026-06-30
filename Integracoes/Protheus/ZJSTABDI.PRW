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

Function U_ZJSTABDI( _oJson, _cEmpFil, _nOpcao, _cResp )
Local _aMsg				:= {}									As Array
Local _cMsg				:= ""									As Character
//Local cMethod 			:= self:GetMethod()						As Character	

Private _aRetMsg 		:= ZJSTABDIMsg()   						As Array			//Carregar tabela com erros
Private _aMsgRet 		:= {}									As Array			//carregar msg de errp

Default _oJson 			:= ""
Default _cEmpFil 		:= ""
Default _nOpcao 		:= 0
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

    If ZJSTABDIIni( @_oJson, _cEmpFil, _nOpcao, _cResp )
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
Static Function ZJSTABDIIni( _oJson, _cEmpFil, _nOpcao, _cResp ) As Logical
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
	_lRet := ZJSTABDIPrc(_oJson, _cEmpresa, _cFilAtu, _nOpcao, _cResp, _cCodTabPad)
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
Static Function ZJSTABDIPrc(_oJson, _cEmpresa, _cFilAtu, _nOpcao,  _cResp, _cCodTabPad)  As Logical
Local _lRet 		:= .F.												As Logical
Local _aStruRelac														As Array
Local _cTabela															As Character

Begin Sequence 
	//Executar validaçao de dados obrigatorios json, para consulta não validar
	_cTabela := Upper(AllTrim(_oJson["referencia"]))
	//_oStruct:GetFields()
    // Valida se a tabela foi informada e existe no Protheus
    If Empty(_cTabela) 
		U_ZRETMsgJson("referencia","Nao localizada referencia "+_cTabela+" nao foi possivel montar estruturas")
		Break	
    EndIf

	//Traz a Estrutura cadastrada na tabela de relacionamento
	_aStruRelac := ZJSTABDIRelac(_cTabela, _cCodTabPad)
	If Len(_aStruRelac) == 0
		 U_ZRETMsgJson("referencia","Não localizado relacionamento codigo "+_cCodTabPad+" tabela "+_cTabela)
		Break
	Endif 

	If 	ZJSTABDIMvc(_oJson, _cTabela, _nOpcao, _aStruRelac)
		_lRet := .T.
	Endif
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
						AllTrim(ZJS->ZJS_REFER),; 
						AllTrim(ZJS->ZJS_CPOSX3),; 
						FwNoAccent(AllTrim(ZJS->ZJS_CPOJSO)),;
						AllTrim(ZJS->ZJS_FUNVLD),; 
						GetSX3Cache(ZJS->ZJS_CPOSX3, "X3_ORDEM")})
        (_cAliasPesq)->(DbSkip())
    EndDo 

End Sequence 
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
Static Function ZJSTABDIMvc(_oJson, _cTabela, _nOpcao, _aStruRelac)
Local _lRet     := .F.                                                          As Logical
Local _oModel                                                                	As Object
Local _oJsItem                                                            		As Object
Local _oJsCampos                                                                As Object
Local _oStruct                                                                  As Object
Local _aErroMVC                                                                 As Array
Local _aRegTab																	As Array
Local _cMens                                                                    As Character                                        
Local _nIdxReg                                                                  As Numeric
// Variáveis para a Rolagem Infinita (Limite/Offset)
Local _nLimite    := 0                                                          As Numeric
Local _nOffset    := 0                                                          As Numeric
Local _nTotalReg  := 0                                                          As Numeric
Local _nInicio    := 1                                                          As Numeric
Local _nFim       := 0                                                          As Numeric
Local _nPosChave  																As Numeric
Local _nPosTab	 																As Numeric								


Begin Sequence
    // Define variáveis de ambiente legadas por compatibilidade
    // 2=Visualizar / 3=Inclusao / 4=Alteracao / 5=Exclusao
    INCLUI := (_nOpcao == 3)
    ALTERA := (_nOpcao == 4)
    DELETE := (_nOpcao == 5)

    // Captura o array de registros da tag "dados"
    _oJsCampos := _oJson["dados"]			//_oJsCampos:HasProperty("chave")
    If ValType(_oJsCampos) != "A" .Or. Len(_oJsCampos) == 0
        U_ZRETMsgJson("jsonerro", "A tag 'dados' deve ser um array preenchido.")
        Break
    Endif
    _nTotalReg := Len(_oJsCampos) 
    // =========================================================================
    // ARQUITETURA PARA ROLAGEM INFINITA (CÁLCULO DE LIMIT / OFFSET)
    // =========================================================================
    If _oJson:HasProperty("limite")
        _nLimite := _oJson["limite"]
    EndIf
    If _oJson:HasProperty("offset")
        _nOffset := _oJson["offset"]
    EndIf
    If _nLimite > 0
        _nInicio := _nOffset + 1
        _nFim    := _nInicio + _nLimite - 1
        If _nFim > _nTotalReg
            _nFim := _nTotalReg
        EndIf
    Else
        _nInicio := 1
        _nFim    := _nTotalReg
    EndIf
    If _nInicio > _nTotalReg
        U_ZRETMsgJson("avisorolagem", "Fim dos registros para este lote de rolagem.")
        Break
    EndIf

    // =========================================================================
    // LOOP PRINCIPAL: Processa o bloco atual da rolagem
    // =========================================================================
    For _nIdxReg := _nInicio To _nFim
        _oJsItem := _oJsCampos[_nIdxReg]
        // =========================================================================
        // POSIONAMENTO DINÂMICO INDIVIDUAL (VISUALIZAR 2, ALTERAÇÃO 4 OU EXCLUSÃO 5)
        // =========================================================================
        //If _nOpcao == 2 .Or. _nOpcao == 4 .Or. _nOpcao == 5
		If Valtype(_oJsItem) <> "A" .Or. Len(_oJsItem) < 2
            _cMens      := "Erro no processo do registro " + cValToChar(_nIdxReg) + ": estrutura faltando" 
            U_ZRETMsgJson("jsonerro", _cMens)
			Break
		Endif 
        If _oJsItem[1]:HasProperty("chave")
			_nPosChave 	:= 1 
			_nPosTab	:= 2 
		Else 
			_nPosChave 	:= 2 
			_nPosTab	:= 1 
		Endif	
		//Processar a chaave
		If !ZPrcChave(_oJsItem[_nPosChave]["chave"], _nOpcao, _cTabela, _aStruRelac, @_aRegTab)
			Break 
		Endif
       	// EXECUÇÃO DO MODELO MVC PARA O ITEM CORRENTE
		aSort( _aStruRelac , , , { |x,y| x[6] < y[6] } )  //Organizar pela ordem 
        _oModel  := MPFormModel():New("ZDYN_MODEL",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/) 
        _oStruct := FWFormStruct(1, _cTabela)
        _oModel:AddFields(_cTabela + "MASTER", /*cOwner*/, _oStruct)
        _oModel:SetOperation(If(_nOpcao == 2,6,_nOpcao))  
        // Ativa o modelo. Se for Visualizar (2), apenas carrega os dados em memória para consulta
        If !_oModel:Activate()
            U_ZRETMsgJson("errorexec", "Problemas ao ativar o modelo no registro " + cValToChar(_nIdxReg))
            Break
        Endif 
        // Se for Visualizar (2), apenas executamos o VldData() para validar regras estruturais (opcional), 
        // mas pulamos o CommitData() para não forçar gravação ou logs indevidos.
		//na consulta ja sai da operação
        If _nOpcao == 2
			If !_oModel:VldData()
            	_aErroMVC   := _oModel:GetErrorMessage()        
            	_cMens      := "Erro no processo do registro " + cValToChar(_nIdxReg) + ": " + AllTrim(_aErroMVC[6])
            	U_ZRETMsgJson("errorexec", _cMens)
            	Break
			Endif	
			_lRet 	:= ZJSTABDIGet( _cTabela, _aStruRelac, _aRegTab, _oJsItem)
			Break
        // Modificações de escrita acontecem apenas em Inclusão (3) ou Alteração (4)
        ElseIf _nOpcao == 3 .Or. _nOpcao == 4
			ZJSTABDIARead(@_oModel, _oJsItem[_nPosTab], _cTabela, _nIdxReg, _aStruRelac)
        Endif   

        // Para as operações de escrita (3, 4, 5) executa a validação e grava no banco
        If !_oModel:VldData() .Or. !_oModel:CommitData()
            _aErroMVC   := _oModel:GetErrorMessage()        
            _cMens      := "Erro no processo do registro " + cValToChar(_nIdxReg) + ": " + AllTrim(_aErroMVC[6])
            U_ZRETMsgJson("errorexec", _cMens)
            Break
        EndIf
        // Desativa o modelo liberando memória
        _oModel:DeActivate()
    Next _nIdxReg
    _lRet := .T.
End Sequence
Return _lRet


/*/{Protheus.doc} ZJSTABDIVld
Carrega Numero do Erro para retorno, retorna com o numero do registro a ser processado se inclusão retornara 0, fara a validação se é permitido a operação
@author DAC - Denilso 
@since 05/06/2026
@version undefined
@param _aMsg, array, descricao
@type function
/*/
Static Function ZPrcChave(_oJsChave, _nOpcao, _cTabela, _aStruRelac, _aRegTab)	As Logical
Local _lRet				:= .T.								As Logical 
Local _nTolera			:= 20								As Numeric
Local _cAliasPesq   	:= GetNextAlias()					As Character
Local _cQuery												As Character
Local _cWhere												As Character
//Local _aRegTab												As Array

Begin Sequence 
	_aRegTab	:= {}
	//Carregar dados referente ao where relacionados a chave no indice 01
	_cWhere 	:=	ZJSTABDIWhere( _oJsChave, _cTabela, _aStruRelac ) 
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
	If (_cAliasPesq)->(Eof()) .And. (_cAliasPesq)->NREGTAB == 0 .And. _nOpcao <> 3
		 U_ZRETMsgJson("referencia","Tipo operacao invalida, registro nao localizado")
		Break
	ElseIf (_cAliasPesq)->(!Eof()) .And. _nOpcao == 3 
		 U_ZRETMsgJson("referencia","Tipo operacao inclusao invalida, registro ja existente")
		Break
	ElseIf (_cAliasPesq)->(!Eof()) .And. _nOpcao <> 3 
		(_cTabela)->(DbGoto((_cAliasPesq)->NREGTAB))   //posicionar registro localizado
	Endif
	If (_cAliasPesq)->NTOTREG > _nTolera 
		 U_ZRETMsgJson("referencia","Retorno de varias linhas, problema com o limite.")
		Break
	Endif 
	//Quando for inclusaõ
	If _nOpcao == 3
		AAdd(_aRegTab, 0)   //quando for inclusão gravo 0
		Break
	Endif 
	(_cAliasPesq)->(DbGotop())
	While (_cAliasPesq)->(!Eof())
		AAdd(_aRegTab, (_cAliasPesq)->NREGTAB)   //quando for inclusão gravo 0
		(_cAliasPesq)->(DbSkip())
	EndDo
End Sequence 
If Len(_aRegTab) == 0 
	_lRet := .F. 
Else
	(_cTabela)->(DbGoto(_aRegTab[1]))
Endif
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
Static Function ZJSTABDIWhere( _oJsChave, _cTabela, _aStruRelac )
Local _cWhere 		:= ""																As Character															
Local _cTab 		:= If(SubsTr(_cTabela,1,1)=="S", SubsTr(_cTabela,2,2), _cTabela )	As Character
Local _cTpCpo																			As Character
Local _cMens 																			As Character
Local _nPos 																			As Numeric
Local _nPosCpo																			As Numeric
Local _aErro		:= {}																As Array 
Local _lRet																				As Logical
Local _xValor
Begin Sequence
	_lRet := .F.
	DbSelectare(_cTabela)
    _aChavesJson := _oJsChave:GetNames()
	//incluo primeiramente a filial
	_cWhere	:= " AND "+_cTab+"_FILIAL = '"+FwxFilial(_cTabela)+"' "
    For _nPos := 1 To Len(_aChavesJson)
        _cChave  := AllTrim(_aChavesJson[_nPos])
        _xValor  := _oJsChave[_aChavesJson[_nPos]]
        If Empty(_xValor)
            Loop
        EndIf
        _nPosCpo := Ascan(_aStruRelac, {|x| AllTrim(x[4]) == _cChave })
        If _nPosCpo == 0
			Aadd(_aErro, "Tag "+AllTrim(_aChavesJson[_nPos])+" nao existe no layout")
			Loop 
		Endif 	
		_cCampo		:= _aStruRelac[ _nPosCpo, 3]
		_nPosTipo 	:= (_cTabela)->(FielDPos(_cCampo)) 
		If _nPosTipo > 0  //valido para não dar erro
			_cTpCpo 	:= TamSx3(_cCampo)[3]
		Else
			_cTpCpo 	:= ""
		Endif 		
		_cWhere += " AND "
		If ValType(_cTpCpo) <> "N"
			_xValor := "'"+_xValor+"'"
		Endif 
		_cWhere += _cCampo +" = "+_xValor+" "
		_lRet := .T.   		//indico que foi preenchido pelo menos com uma condiçãoa  
    Next _nPos
End Sequence 
//Caso nao tenha erro e nem tag indormada
If !_lRet .And. Len(_aErro) == 0
	Aadd(_aErro, "Nao informado Tag para processo")
Endif 
//caso lguma tag ocorreu erro
If Len(_aErro) > 0 
	_cMens := ""
	For _nPos := 1 To Len(_aErro)
		_cMens += _aErro[_nPos] +If(_nPos < Len(_aErro),", ","")
	Next	
	U_ZRETMsgJson("jsonerro","Problemas com a chave "+_cMens)
	_cWhere := ""
Endif 
Return _cWhere


/*/{Protheus.doc} ZJSTABDIGet
Gerar Json para retorno Get
@author DAC - Denilso
@since  06/06/2026
@version undefined
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/
Static Function ZJSTABDIGet( _cTabela, _aStruRelac, _aRegTab, _oJsItem)
Local _nPos 								As Numeric			
Local _nPosCpo								As Numeric
Local _nCount 								As Numeric		
Local _nPosItem								As Numeric	
Local _aDados 								As Array
Local _aChave 								As Array
Local _xValor								As Variavel

Begin Sequence 
	//ordeno
	aSort( _aStruRelac , , , { |x,y| x[4] < y[4] } )
	DbSelectArea(_cTabela)
	(_cTabela)->(DbGotop())
	_aDados := {}
	_aChave := {}
	
	//Retorno achave zerado
	AAdd(_aChave, JsonObject():new())
	If Len(_aRegTab) == 0  
		//adiciono retorno em branco
		Aadd(_aDados, JsonObject():new())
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
			_nPosCpo	:= FieldPos(AllTrim(_aStruRelac[_nPos,3]))
			_xValor 	:= (_cTabela)->(FieldGet(_nPosCpo))
			_xValor 	:= RetGetCpo( _xValor, _aStruRelac[_nPos,3])
			_aDados[_nPosItem][FwNoAccent(AllTrim(_aStruRelac[_nPos,4]))] := _xValor
		Next _nPos
	Next _nCount 	 
End Sequence 
//_oJsonRet variavel sttica
_oJsonRet 						:= JsonObject():new()
_oJsonRet['dados'] 				:= JsonObject():New()
_oJsonRet['dados']["chave"] 	:= _aChave 		   //_oJsItem["chave"]
_oJsonRet["dados"]["tabela"] 	:= _aDados
Return .T.



/*/{Protheus.doc} ZJSTABDIARead
Gerar Json para retorno Get
@author DAC - Denilso
@since  06/06/2026
@version undefined
@param nCode, numeric, descricao
@param cMsg, characters, descricao
@type function
/*/

Static Function	ZJSTABDIARead(_oModel, _oJsItem, _cTabela, _nIdxReg, _aStruRelac)		
Local _lRet 		:= .T.
Local _aCampos    	 
Local _oModelComp 	:= _oModel:GetModel(_cTabela + "MASTER")
Local _nPos 
Local _cChave 
Local _cCampo 
Local _nPosCpo 
Local _xValor	
Local _cMens				

Begin Sequence 	
	If Valtype(_oJsItem["tabela"]) <> "J"
        _cMens      := "Erro no processo do registro " + cValToChar(_nIdxReg) + ": estrutura nao json [tabela]" 
        U_ZRETMsgJson("jsonerro", _cMens)
		_lRet := .F. 
		Break
	Endif 
	_aCampos    	:= _oJsItem["tabela"]:GetNames()
	For _nPos := 1 To Len(_aCampos)
        _cChave := AllTrim(_aCampos[_nPos])
        If _cChave == "chave"
            Loop
        EndIf
        _xValor := _oJsItem["tabela"][_aCampos[_nPos]]
        _nPosCpo := ascan(_aStruRelac, {|x| AllTrim(x[4]) == _cChave })
        If _nPosCpo == 0
            _cMens    := "Erro no registro " + cValToChar(_nIdxReg) + " - tag [" + _cChave + "]: nao existe no layout "
            U_ZRETMsgJson("errovalidacao", _cMens)
			_lRet := .F.
			Break
        Endif 
                
        _cCampo := Upper(AllTrim(_aStruRelac[_nPosCpo, 3]))
        _xValor := RetValidCpo(_xValor, _cCampo)
        If !_oModelComp:SetValue(_cCampo, _xValor, .T.)
            _aErroMVC := _oModel:GetErrorMessage()
            _cMens    := "Erro no registro " + cValToChar(_nIdxReg) + " - Campo [" + _cCampo + "]: " + AllTrim(_aErroMVC[6])
            U_ZRETMsgJson("errovalidacao", _cMens)
			_lRet := .F.
            Break
        EndIf
    Next _nPos
    //If _oModel:GetErrorMessage() != Nil; Break; EndIf
    // Suas validações customizadas
    //ZExecFun(_aStruRelac, _oModel)
            
    //_aErroMVC := ZVldOCJSon(_aStruRelac, _oModel)
	//If Len(_aRetErro) > 0
    //	Break
	//EndIf
End Sequene
Return _lRet 


//retornar campo
Static Function RetValidCpo( _xValor, _cCampo)
Local _cTpCpo 	:= TamSx3(_cCampo)[3]  		As CharacTer
Local _cTpCpoV	:= ValType(_xValor)			As CharacTer			
Local _xRet 	:= _xValor					As Character 

	If _cTpCpoV == "C" .And. _cTpCpo == "N"
		_xRet	:= Val(_xValor) 
	ElseIf _cTpCpoV == "C" .And. _cTpCpo == "D"
		_xRet	:= StoD(_xValor) 
	ElseIf _cTpCpoV == "C" .And. _cTpCpo == "L" .And. AllTrim(_xValor) == "TRUE" 
		_xRet := .T.
	ElseIf _cTpCpoV == "C" .And. _cTpCpo == "L" .And. AllTrim(_xValor) == "FALSE" 
		_xRet := .F.
	Else 
		_xRet := AllTrim(_xRet)
	Endif 
Return _xRet



Static Function RetGetCpo( _xValor, _cCampo)
Local _cTpCpo 	:= TamSx3(_cCampo)[3]  		As CharacTer
Local _cTpCpoV	:= ValType(_xValor)			As CharacTer			
Local _xRet 	:= _xValor					As Character 

	If _cTpCpoV == "N" .And. _cTpCpo == "N"
		_xRet	:= _xValor 
	ElseIf _cTpCpoV == "D" .And. _cTpCpo == "D"
		_xRet	:= DtoS(_xValor) 
	ElseIf _cTpCpoV == "L" .And. _cTpCpo == "L" .And. _xValor
		_xRet := "TRUE"
	ElseIf _cTpCpoV == "L" .And. _cTpCpo == "L" .And. !_xValor
		_xRet := "FALSE"
	ElseIf _cTpCpoV == "C" .And. _cTpCpo == "C" 
		_xRet := AllTrim(_xRet)
	Endif 
Return _xRet


/*/{Protheus.doc} ZVldOCJS
//Verifica informacoes de campos obrigatorios nos arquivos Json 
@author DAC - Denilso
@since 05/06/2026
@version undefined
@param _aMsg, array, descricao
@type function
/*/
Static Function ZVldOCJSon( _aCposGrv, _oModel)
/*
Local _lObrigatorio    								As Logical
Local _nPos             							As Numeric
Local _nPosCpo										As Numeric
Local _cCampo        								As Character		
Local _cValid										As CharacTer
*/
Local _aNoCpo		 								As Array

Begin Sequence    
	//_aCpoStruct := _oStruct:GetFields() 		// Retorna a estrutura lida do SX3
 	_aNoCpo		:= {} 							

	If Len(_aNoCpo) > 0
		Break
	Endif 
End Sequence 	
Return _aNoCpo


/*
	_oJson["dados"
    // Se o nó de dados estiver vazio, já barra a requisição
    If ValType(_aDadosJson) != "A" .Or. Len(_aDadosJson) == 0
		_AAdd(aNoCpo, "Nao informado dados no Json. ")
		Break
    EndIf

    // Varre todos os campos que existem na tabela pelo dicionário Protheus
    For _nPos := 1 To Len(_aStruRelac)
        _cCampo   := AllTrim(Upper(_aStruRelac[_nPos][3]))  // Nome físico do campo (Ex: A2_NOME)
        // Se o campo obrigatório for a FILIAL, desconsideramos, pois o Protheus preenche sozinho
        If Right(_cCampo, 6) == "_FILIAL"
            Loop
        EndIf
    	//Verificr se os campos são obrigatorios
        _lObrigatorio := X3Obrigat(_cCampo)
        // Se o campo for obrigatório no dicionário...
        If _lObrigatorio
  			_nPosCpo 	:= Ascan(_aStruRelac,{|x| AllTrim(x[3]) == _cCampo})
			_cValid		:= AllTrim(_aStruRelac[_nPosCpo, 4]) 
            // 1. Verifica se a propriedade existe no JSON
            // 2. Se existir, verifica se o conteúdo não está vazio (convertido para string para avaliar)
            If !_aDadosJson[1]:HasProperty(_cValid) .Or. Empty(cValToChar(_aDadosJson[1][_cValid]))
				Aadd(_aNoCpo, _cValid )
            EndIf
        EndIf
    Next _nPos

*/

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
	Aadd(_aRet, {408,	"avisorolagem"		, .F.	, .F., 	"Fim de registro rolagem"})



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



//Exeutar funcionlidde ref cadastro SJS
Static Function ZExecFun(_aStruRelac, _oModel)
Local _lRet := .T. 
Local _nPos
Local _cFuncao

	aSort( _aStruRelac , , , { |x,y| x[6] < y[6] } )  //Organizar pela ordem 
// Verifica se a operação atual é de INCLUSÃO
    If oModel:GetOperation() == MODEL_OPERATION_INSERT
        // Carrega o inicializador padrão setando o valor diretamente
        // Exemplo: Preenche o campo CAMPO_A com a Data do Sistema ou valor de outro campo
        oModelSub:SetValue("CAMPO_A", dDataBase)
    EndIf

	For _nPos := 1 To Len(_aStruRelac)
		_cFuncao := AllTrim(_aStruRelac[_nPos,5])
		If SubsTr(_cFuncao,1,2) <> "U_"
			_cFuncao := "U_"+_cFuncao
		Endif 	
		If ExistBlock(_cFuncao)
    		ExecBlock(_cFuncao, .F., .F., {_oModel})
		Endif	
	Next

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
