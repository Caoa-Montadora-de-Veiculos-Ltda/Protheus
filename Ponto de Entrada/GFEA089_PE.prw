#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} GFEA089
Ponto de Entrada em MVC CENTROS DE CUSTO  x CONTA                  
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 15/03/2026
			Implementado pois não possui PE no principal abrira quando visualizar, alterar
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function GFEA089()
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
	        Aadd( _xRet, {"Audit Trail Reg/Cidades"	, "Audit Trail	Região X Cidades"  	, {| |  U_ZGENAUDIT("GUH" , /*GUH->(Recno())*/, _oObjeto) }})
	        Aadd( _xRet, {"Audit Trail Reg/Cidades"	, "Audit Trail	Região X Cidades"  	, {| |  U_ZGFEA089A("GUM" , /*GUM->(Recno())*/, _oObjeto) }})

    End Case

End Sequence
RestArea(_aArea)
Return _xRet

//
Function U_ZGFEA089A(_cTabela, _nRecno , _oObj )
Local _cFilial										As Character
Local _cCCusto 										As Character
Local _cCtaCtb 										As Character
Local _nReg											As Numeric
Local _aArea		:= GetArea()					As Array	

Default _cTabela := ""

Begin Sequence
	_cCCusto := ""
	/*If _cTabela == "GUH"   //Centro custo
		_nReg := GUH->(Recno())
		If Type("M->GUH_CCUSTO") == "C"
			If Empty(GUH->GUH_CCUSTO) .Or. ( !Empty(M->GUH_CCUSTO) .And. GUH->GUH_CCUSTO <> M->GUH_CCUSTO)
				_cFilial	:= FwxFilial("GU9") 
				_cCCusto 	:= M->GUH_CCUSTO 
			ElseIf Type("M->GUH_CCUSTO") == "C" .And. !Empty(M->GUH_CCUSTO) .And. GUH->GUH_CCUSTO == M->GUH_CCUSTO
				_cFilial	:= FwxFilial("GU9") 
				_cCCusto 	:= M->GUH_CCUSTO 
			Endif
		Endif	
		If !Empty(_cCCusto)
			GUH->(DbSetOrder(1))  //GUH_FILIAL+GUH_CCUSTO 
			GUH->(DbSeek(_cFilial+_cCCusto))
		Endif
		_nRecno := GUH->(Recno())
		GUH->(DbGoto(_nReg))
		*/
		
	If _cTabela == "GUM"   //CIDADE
		_nReg := GUM->(Recno())
		GUM->(DbSetOrder(1))//GUM_FILIAL+GUM_CCUSTO+GUM_CTACTB 
		_nPos 		:= 2
		_nLinha		:= _OOBJ:AALLSUBMODELS[2]:NLINE	
		_cFilial 	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][1]
		_cCCusto  	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][2]
		_cCtaCtb  	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][3]
		If Empty(_cCtaCtb)
			Break
		Endif
		GUM->(DBSEEK(_cFilial+_cCCusto+_cCtaCtb))
		_nRecno :=  GUM->(Recno())
		GUM->(DbGoto(_nReg))
	Endif
	U_ZGENAUDIT(_cTabela, _nRecno) 

End Sequence
RestArea(_aArea)
Return Nil


