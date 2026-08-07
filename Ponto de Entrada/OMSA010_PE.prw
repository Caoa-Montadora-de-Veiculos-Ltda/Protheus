#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} OMSA010
Ponto de Entrada em TABELA DE FRETES             
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 28/03/2026
			Implementado pois não possui PE no principal abrira quando visualizar, alterar
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function OMSA010()
Local _aArea        := GetArea()                                As Array
Local _aParam       := PARAMIXB                                 As Array
Local _oObjeto                                                  As Object
Local _cIdPonto                                                 As Character
Local _cIdModel                                                 As Character
Local _nOpc                                                     As Numeric
Local _xRet         := .T.
Local _nLinha       := 0
Local _cGrpPec      := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
Local oModel        := FWModelActive()

Begin Sequence

    If _aParam == NIL 
		Break
	Endif
	oModel      := _aParam[1] // Objeto do Modelo de Dados ativo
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
			IF ( AllTrim(FWCodFil()) $ _cGrpPec ) .AND. DA1->DA1_CODTAB = '007'  //Alterado p/ Tabela 007 validar duplicidade (inclui/altera) FR
    	        oModel:SetPrimaryKey({DA1->DA1_FILIAL, DA1->DA1_CODTAB, DA1->DA1_CODPRO})
            ENDIF
		Case _cIdPonto == "MODELPRE"			//Chamada antes da alteração de qualquer campo do modelo			
    	Case _cIdPonto == "MODELPOS"			//Chamada na validação total do modelo	
    	Case _cIdPonto == "FORMPRE"			//Chamada antes da alteração de qualquer campo do formulário
			IF ( AllTrim(FWCodFil()) $ _cGrpPec ) .AND. DA1->DA1_CODTAB = '007'  //Alterado p/ Tabela 007 validar duplicidade (inclui/altera) FR
    	        oModel:SetPrimaryKey({DA1->DA1_FILIAL, DA1->DA1_CODTAB, DA1->DA1_CODPRO})
            ENDIF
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
    	Case _cIdPonto == "MODELCOMMITTTS"	//Chamada após a gravação total do modelo e dentro da transação			
    	Case _cIdPonto == "MODELCOMMITNTTS" 	//Após a gravação total do modelo e fora da transação.
    	Case _cIdPonto == "FORMCOMMITTTSPRE"	//Chamada antes da gravação da tabela do formulário			
    	Case _cIdPonto == "FORMCOMMITTTSPOS"	//Chamada após a gravação da tabela do formulário			
    	Case _cIdPonto == "MODELCANCEL"		//Cancelamento			
    	Case _cIdPonto == "BUTTONBAR"		//Adicionar botao
            //Criar um botão na barra de botões da rotina
			_xRet := {}
	        Aadd(_xRet, {"Audit Trail Tabela"	, "Audit Trail Tabela de Preço"	, {| |  U_ZGENAUDIT("DA0", DA0->(Recno())) 		}})	//TRIBUTACOES ICMS     
			Aadd(_xRet, {"Audit Trail Itens"	, "Audit Trail Itens de Preço"	, {| |  U_ZOMSA010( "DA1", /*nReg*/ , _oObjeto) }})	//EXCECOES      
    End Case

End Sequence
RestArea(_aArea)
Return _xRet


Function U_ZOMSA010(_cTabela, _nRecno , _oObj)
Local _aCampos										As Array
Local _nLinha										As Numeric
Local _nPos											As Numeric
Local _cFilial										As Character
Local _cId											As Character	
Local _cCodTab										As Character
Local _cCodPro										As Character
Local _cItem 										As Character

Default _cTabela 	:= ""
Default _nRecno		:= 0

Begin Sequence
	If Empty(_cTabela)
		Break 
	Endif
	_nPos		:= 2
	_nLinha		:= _OOBJ:AALLSUBMODELS[_nPos]:NLINE	
	_cId 		:= _OOBJ:AALLSUBMODELS[_nPos]:CID
	_aCampos	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1]

	If _cTabela == "DA1"      
		_cFilial 		:= DA0->DA0_FILIAL 
		_cCodTab  		:= DA0->DA0_CODTAB 
		_cItem 			:= _aCampos[03] 
		_cCodPro		:= _aCampos[06] 
		If Empty(_cCodTab) .Or. Empty(_cItem) .Or. Empty(_cCodPro) 
			Break
		Endif 
		DA1->(DbSetOrder(2)) //DA1_FILIAL+DA1_CODPRO+DA1_CODTAB+DA1_ITEM   	
		If DA1->(DbSeek(_cFilial+_cCodPro+_cCodTab+_cItem))
			_nRecno := DA1->(Recno())
		Endif
	Endif
	U_ZGENAUDIT(_cTabela, _nRecno) 
End Sequence

Return Nil
