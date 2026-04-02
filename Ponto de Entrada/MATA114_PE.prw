#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} MATA114
Ponto de Entrada em MVC Grupo de Aprovação.                 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 21/03/2026
			Implementado pois não possui PE no principal abrira quando visualizar, alterar
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MATA114()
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
	        Aadd(_xRet, {"Audit Trail Grupo Aprovador"	, "Audit Trail Grupo de Aprovação"		, {| |  U_ZGENAUDIT("SAL", SAL->(Recno())) 		}})	//Grupo de Aprovação             
	        //Aadd(_xRet, {"Audit Trail Grupo Aprovador"	, "Audit Trail Grupo de Aprovação"		, {| |  U_ZMATA114( "SAL", /*nReg*/ , _oObjeto) }}) //Grupo de Aprovação             
			Aadd(_xRet, {"Audit Trail Aprovadores"		, "Audit Trail Aprovadores"				, {| |  U_ZMATA114( "SAL", /*nReg*/ , _oObjeto) }})	//Aprovadores      
			Aadd(_xRet, {"Audit Trail Entidades Cont"	, "Audit Trail Entidades Cont"			, {| |  U_ZMATA114( "DBL", /*nReg*/ , _oObjeto) }})	//Entidades Contabil      
	        Aadd(_xRet, {"Audit Trail Tp Comp X Apro"	, "Audit Trail Tp Compra X Aprovadoe"	, {| |  U_ZMATA114( "DHM", /*nReg*/ , _oObjeto) }})	//Tipo Compra X Aprovadoe         
			//Avaliar tipo documento
    End Case

End Sequence
RestArea(_aArea)
Return _xRet


Function U_ZMATA114(_cTabela, _nRecno , _oObj)
Local _aArea        := GetArea()               		As Array
Local _aTabela		:= {}							As Array
Local _aCampos										As Array
Local _nLinha										As Numeric
Local _nPos											As Numeric
Local _nReg 										As Numeric
Local _cFilial										As Character
Local _cGrupo 										As Character
Local _cItem										As Character
Local _cAprov										As Character
Local _cTpCon										As Character
Local _cId											As Character	 	

Default _cTabela 	:= ""
Default _nRecno		:= 0

Begin Sequence
	_nReg := SAL->(Recno())
	If Empty(_cTabela)
		Break 
	Endif

	//Abas criadas no obj
	Aadd( _aTabela, "XXX")		// 01
	Aadd( _aTabela, "SAL")		// 02
	Aadd( _aTabela, "DBL")		// 03	
	Aadd( _aTabela, "DHM")		// 04

	_nPos := Ascan(_aTabela, _cTabela) 
	If _nPos == 0 
		Break
	Endif 
	_nLinha		:= _OOBJ:AALLSUBMODELS[_nPos]:NLINE	
	_cId 		:= _OOBJ:AALLSUBMODELS[_nPos]:CID
	_aCampos	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1]

	If _cTabela == "SAL"   //NEGOCIACAO TABELA DE FRETE    
		_cFilial 	:= _aCampos[01] 
		_cGrupo  	:= SAL->AL_COD 
		_cItem  	:= _aCampos[02] 
		If Empty(_cGrupo) .Or. Empty(_cItem)
			Break
		Endif 
		SAL->(DbSetOrder(1)) //AL_FILIAL+AL_COD+AL_ITEM        	
		If SAL->(DbSeek(_cFilial+_cGrupo+_cItem))
			_nRecno := SAL->(Recno())
		Endif	
	ElseIf _cTabela == "DBL"   //NEGOCIACAO TABELA DE FRETE    
		_cFilial 	:= _aCampos[01] 
		_cGrupo  	:= _aCampos[02] 
		_cItem  	:= _aCampos[03] 
		_cCCusto	:= _aCampos[04]
		If Empty(_cGrupo) .Or. Empty(_cItem)
			Break
		Endif 
		DBL->(DbSetOrder(1)) //DBL_FILIAL+DBL_GRUPO+DBL_ITEM   	
		If DBL->(DbSeek(_cFilial+_cGrupo+_cItem+_cCCusto))
			_nRecno := DBL->(Recno())
		Endif	
	ElseIf _cTabela == "DHM"      		
		_cFilial 	:= _aCampos[01]
		_cGrupo  	:= _aCampos[02]
		_cAprov  	:= _aCampos[03]
		_cTpCon  	:= _aCampos[04]
		If Empty(_cGrupo) .Or. Empty(_cAprov)
			Break
		Endif 
		DHM->(DbSetOrder(1)) //DHM_FILIAL+DHM_GRUPO+DHM_APROV+DHM_TIPCOM    	
		If DHM->(DbSeek(_cFilial+_cGrupo+_cAprov+_cTpCon))
			_nRecno := DBL->(Recno())
		Endif	
	Endif
	U_ZGENAUDIT(_cTabela, _nRecno) 

End Sequence
SAL->(DbGoto(_nReg))
RestArea(_aArea)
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
