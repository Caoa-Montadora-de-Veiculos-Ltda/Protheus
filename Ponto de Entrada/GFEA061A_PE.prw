#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} GFEA061A
Ponto de Entrada em MVC Negociação da tabela de frete.                 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 21/03/2026
			Implementado pois não possui PE no principal abrira quando visualizar, alterar
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function GFEA061A()
Local _aArea        := GetArea()                                As Array
Local _aParam       := PARAMIXB                                 As Array
Local _oObjeto                                                  As Object
Local _cIdPonto                                                 As Character
Local _cIdModel                                                 As Character
Local _nOpc                                                     As Numeric
Local _xRet      := .T.

Begin Sequence

    If _aParam == NIL 
		Break
	Endif
	_oObjeto  	:= _aParam[1]	//Objeto do formulário ou do modelo, conforme o caso 
	_cIdPonto 	:= _aParam[2]	//ID do local de execução do ponto de entrada
    _cIdModel 	:= _aParam[3]	//ID do formulário
    _nOpc 	  	:= _oObjeto:GetOperation()
	_lIsGrid  	:= "GRID" $ _oObjeto:ClassName()
	_cClasse 	:= _oObjeto:ClassName()

	If _lIsGrid
		_nQtdLinhas := _oObjeto:GetQtdLine()
		_nLinha     := _oObjeto:nLine
	EndIf

    Do Case			

		Case _cIdPonto == "MODELVLDACTIVE"	//Chamada na ativação do modelo			
    	Case _cIdPonto == "MODELPRE"			//Chamada antes da alteração de qualquer campo do modelo			
    	Case _cIdPonto == "MODELPOS"			//Chamada na validação total do modelo	
    	Case _cIdPonto == "FORMPRE"			//Chamada antes da alteração de qualquer campo do formulário			
    	Case _cIdPonto == "FORMPOS"			//Chamada na validação total do formulário
		    /*
            If _cIdPonto == "XXXX"           //Verifica o Model
				//Verifica se é Contrato
				If ... 	
				EndIf
			EndIf
            */
    	Case _cIdPonto == "FORMLINEPRE"		//Chamada na pré validação da linha do formulário			
    	Case _cIdPonto == "FORMLINEPOS"		//Chamada na validação da linha do formulário		
    	Case _cIdPonto == "FORMLINEPOS"		//Chamada na validação da linha do formulário		
    	Case _cIdPonto == "MODELCOMMITTTS"	//Chamada após a gravação total do modelo e dentro da transação			
    	Case _cIdPonto == "MODELCOMMITNTTS" 	//Após a gravação total do modelo e fora da transação.
    	Case _cIdPonto == "FORMCOMMITTTSPRE"	//Chamada antes da gravação da tabela do formulário			
    	Case _cIdPonto == "FORMCOMMITTTSPOS"	//Chamada após a gravação da tabela do formulário			
    	Case _cIdPonto == "MODELCANCEL"		//Cancelamento			
    	Case _cIdPonto == "BUTTONBAR"		//Adicionar botao
            //Criar um botão na barra de botões da rotina
		    _xRet := {}
	        Aadd(_xRet, {"Audit Trail Neg. Frete"	, "Audit Trail Negociacao tsbela Frete"	, {| |  U_ZGENAUDIT("GV9", GV9->(Recno())) 		}})	//NEGOCIACAO TABELA DE FRETE             
			Aadd(_xRet, {"Audit Trail Comp. Frete"	, "Audit Trail Componente Tabela Frete"	, {| |  U_ZGFE061A( "GUY", /*nReg*/ , _oObjeto) }})	//COMPONENTE TABELA FRETE      
	        Aadd(_xRet, {"Audit Trail Rota Frete"	, "Audit Trail Faixa Rota de Frete"		, {| |  U_ZGFE061A( "GV8", /*nReg*/ , _oObjeto) }})	//ROTA DA TABELA DE FRETE         
	        Aadd(_xRet, {"Audit Trail Faixa Veiculo", "Audit Trail Faixa Tipo Veiculo"		, {| |  U_ZGFE061A( "GV7", /*nReg*/ , _oObjeto) }})	//FAIXA/TP VEIC TAB FRETE  
	        Aadd(_xRet, {"Audit Trail Faixa Entrega", "Audit Trail Faixa Entreg de Frete"	, {| |  U_ZGFE061A( "GUZ", /*nReg*/ , _oObjeto) }})	//FAIXA DE ENTREGA TABELA DE FRETE         
    End Case

End Sequence
RestArea(_aArea)
Return _xRet


Function U_ZGFE061A(_cTabela, _nRecno , _oObj)
Local _aTabela		:= {}							As Array
Local _aCampos										As Array
Local _nLinha										As Numeric
Local _nPos											As Numeric
Local _cFilial										As Character
Local _cEmit 										As Character
Local _cNrTab										As Character
Local _cNrReg										As Character
Local _cDComp										As Character
Local _cId											As Character	 	

Default _cTabela 	:= ""
Default _nRecno		:= 0

Begin Sequence
	If Empty(_cTabela)
		Break 
	Endif
	//Abas criadas no obj
	Aadd( _aTabela, "GV9")		// 01
	Aadd( _aTabela, "GUZ")		// 02	
	Aadd( _aTabela, "GUY")		// 03
	Aadd( _aTabela, "GV8")		// 04
	Aadd( _aTabela, "GV7")		// 05
	Aadd( _aTabela, "GVQ")		// 06
	Aadd( _aTabela, "GUC")		// 07

	_nPos := Ascan(_aTabela, _cTabela) 
	If _nPos == 0 
		Break
	Endif 
	_nLinha		:= _OOBJ:AALLSUBMODELS[_nPos]:NLINE	
	_cId 		:= _OOBJ:AALLSUBMODELS[_nPos]:CID
	_aCampos	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1]

	If _cTabela == "GUY"   //NEGOCIACAO TABELA DE FRETE    
		_cFilial 	:= _aCampos[01] 
		_cEmit  	:= _aCampos[02] 
		_cNrTab  	:= _aCampos[04] 
		_cNrReg  	:= _aCampos[06] 
		_cDComp 	:= _aCampos[07] 
		If Empty(_cEmit) .Or. Empty(_cNrTab)
			Break
		Endif 
		GUY->(DbSetOrder(1)) //GUY_FILIAL+GUY_CDEMIT+GUY_NRTAB+GUY_NRNEG+GUY_CDCOMP   	
		If GUY->(DbSeek(_cFilial+_cEmit+_cNrTab+_cNrReg+_cDComp))
			_nRecno := GUY->(Recno())
		Endif	
	ElseIf _cTabela == "GV7"      		
		_cFilial 	:= _aCampos[01]
		_cEmit  	:= _aCampos[02]
		_cNrTab  	:= _aCampos[04]
		_cNrReg  	:= _aCampos[06]
		_cDComp 	:= _aCampos[07]
		If Empty(_cEmit) .Or. Empty(_cNrTab)
			Break
		Endif 
		GV7->(DbSetOrder(1)) //GV7_FILIAL+GV7_CDEMIT+GV7_NRTAB+GV7_NRNEG+GV7_CDFXTV   	
		If GV7->(DbSeek(_cFilial+_cEmit+_cNrTab+_cNrReg+_cDComp))
			_nRecno := GV7->(Recno())
		Endif 	
	ElseIf _cTabela == "GV8"         		
		_cFilial 	:= _aCampos[01]
		_cEmit  	:= _aCampos[02]
		_cNrTab  	:= _aCampos[04]
		_cNrReg  	:= _aCampos[06]
		_cDComp 	:= _aCampos[07]
		If Empty(_cEmit) .Or. Empty(_cNrTab)
			Break
		Endif 
		GV8->(DbSetOrder(1)) //GV8_FILIAL+GV8_CDEMIT+GV8_NRTAB+GV8_NRNEG+GV8_NRROTA   	
		If GV8->(DbSeek(_cFilial+_cEmit+_cNrTab+_cNrReg+_cDComp))
			_nRecno := GV8->(Recno())
		Endif 	
	ElseIf _cTabela == "GUZ"   //FAIXA DE ENTREGA TABELA DE FRETE    
		_cFilial 	:= _aCampos[01] 
		_cEmit  	:= _aCampos[02] 
		_cNrTab  	:= _aCampos[03] 
		_cNrReg  	:= _aCampos[04] 
		_cDComp 	:= _aCampos[05] 
		If Empty(_cEmit) .Or. Empty(_cNrTab)
			Break
		Endif 
		GUZ->(DbSetOrder(1)) //GUZ_FILIAL+GUZ_CDEMIT+GUZ_NRTAB+GUZ_NRNEG+GUZ_SEQFAI   	
		If GUZ->(DbSeek(_cFilial+_cEmit+_cNrTab+_cNrReg+_cDComp))
			_nRecno := GUY->(Recno())
		Endif 	
	Endif
	U_ZGENAUDIT(_cTabela, _nRecno) 

End Sequence

Return Nil

//LACTIVATE =.T.


/*
Local oFolder := oView:GetFolder("MEU_ID_FOLDER") // Substitua pelo ID do seu folder no ViewDef
Local nAbaAtiva := 0

If oFolder <> Nil
    nAbaAtiva := oFolder:nActivePage
    
    // Exemplo de ação baseada na aba
    If nAbaAtiva == 1
*/
/*
If !oModelGUY:IsDeleted()
		    For nI := 1 To oModelGUY:GetQtdLine()
				oModelGUY:GoLine( nI )

Local nLine       := oModel:getLine()
Local nI
Local lRet        := .T.
Local cGUY_CDCOMP := FwFldGet("GUY_CDCOMP",nLine)
Local oModelPai   := FWMODELACTIVE()
Local lVlDir      := .F. //Variavel que indica se a negociação já possui um valor diario informado para ela.
Local cVlADir
Local cTpComp
Local lAddCpMin := .F.
Local oModelGV9 := oModelPai:GetModel("GFEA061A_GV9")


//Salva os campos 'GV7_CDEMIT','GV7_NRTAB', 'GV7_NRNEG' com as informações da negociação
If lRet
	oModel:LoadValue('GUY_CDEMIT',GVA->GVA_CDEMIT)

	oModel:LoadValue('GUY_NRTAB',GVA->GVA_NRTAB)

	oModel:LoadValue('GUY_NRNEG',oModelPai:GetValue( 'GFEA061A_GV9', 'GV9_NRNEG' ))
*/
