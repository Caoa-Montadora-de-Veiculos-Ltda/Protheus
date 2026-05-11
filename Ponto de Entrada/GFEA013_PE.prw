#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} GFEA013
Ponto de Entrada em EXCECOES DE TRIBUTACAO DE ICMS              
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 15/03/2026
			Implementado pois não possui PE no principal abrira quando visualizar, alterar
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function GFEA013()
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
	        Aadd(_xRet, {"Audit Trail Neg. Frete"	, "Audit Trail Tributacoes ICMS", {| |  U_ZGENAUDIT("GUT", GUT->(Recno())) 		}})	//TRIBUTACOES ICMS     
			Aadd(_xRet, {"Audit Trail Comp. Frete"	, "Audit Trail Excecoes"		, {| |  U_ZGFE013A( "GUR", /*nReg*/ , _oObjeto) }})	//EXCECOES      
    End Case

End Sequence
RestArea(_aArea)
Return _xRet


Function U_ZGFE013A(_cTabela, _nRecno , _oObj)
Local _aCampos										As Array
Local _nLinha										As Numeric
Local _nPos											As Numeric
Local _cFilial										As Character
Local _cId											As Character	
Local _cUF  										As Character
Local _cUFDest										As Character
Local _cTipoItem 									As Character
Local _cTipoOper  									As Character
Local _cClassFrete									As Character
Local _cTranspCont									As Character	
Local _cRegTribut 									As Character
Local _cRemContrib									As Character		
Local _cRegTribRem									As Character
Local _cDesContrib									As Character
Local _cRegTribDes									As Character
Local _cUso		 									As Character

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

	If _cTabela == "GUR"      
		_cFilial 		:= GUT->GUT_FILIAL 
		_cUF  			:= GUT->GUT_UF 
		_cUFDest		:= _aCampos[03] 
		_cTipoItem 		:= _aCampos[04] 
		_cTipoOper  	:= _aCampos[05] 
		_cClassFrete	:= _aCampos[06] 
		_cTranspCont	:= _aCampos[07] 
		_cRegTribut 	:= _aCampos[08] 
		_cRemContrib	:= _aCampos[09] 
		_cRegTribRem	:= _aCampos[10] 
		_cDesContrib	:= _aCampos[11] 
		_cRegTribDes	:= _aCampos[12] 
		_cUso			:= _aCampos[13] 

		If Empty(_cUF) .Or. Empty(_cUFDest) .Or. Empty(_cTipoItem) .Or. Empty(_cClassFrete) .Or. Empty(_cRegTribut)
			Break
		Endif 
		GUR->(DbSetOrder(1)) ////GUR_FILIAL+GUR_UF+GUR_UFDEST+GUR_TPITEM+GUR_CDTPOP+GUR_TPCLFR+GUR_TRIBT+GUR_TRTRAN+GUR_TRIBR+GUR_TRREM+GUR_TRIBD+GUR_TRDEST+GUR_USO    	
		If GUR->(DbSeek(_cFilial+_cUF+_cUFDest+_cTipoItem+_cTipoOper+_cClassFrete+_cTranspCont+_cRegTribut+_cRemContrib+_cRegTribRem+_cDesContrib+_cRegTribDes+_cUso))
			_nRecno := GUR->(Recno())
		Endif
	Endif
	U_ZGENAUDIT(_cTabela, _nRecno) 
End Sequence

Return Nil
