#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} GFEA021
Ponto de Entrada em MVC REGIAO X CIDADE               
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 15/03/2026
			Implementado pois não possui PE no principal abrira quando visualizar, alterar
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function GFEA021C()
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
			Aadd( _xRet, {"Audit Trail Regioes"		, "Audit Trail Regioes"  			, {| |  U_ZGENAUDIT("GU9" , GU9->(Recno()), _oObjeto) }})
	        Aadd( _xRet, {"Audit Trail Reg/Cidades"	, "Audit Trail	Região X Cidades"  	, {| |  U_ZGFEA21C("GUA" , GUA->(Recno()), _oObjeto) }})

    End Case

End Sequence
RestArea(_aArea)
Return _xRet

//
Function U_ZGFEA21C(_cTabela, _nRecno , _oObj )
Local _cFilial										As Character
Local _cNrReg 										As Character
Local _cNrRcID 										As Character
Local _cNrCEP										As Character
Local _cRegiao										As Character
Local _nReg											As Numeric
Local _aArea		:= GetArea()					As Array	

Default _cTabela := ""

Begin Sequence
	_cNrReg := ""
	/*
	If _cTabela == "GU9"   
		_nReg := GU9->(Recno())
		iF Type("M->GU9_NRREG") == "C" 
			If Empty(GU9->GU9_NRREG) .Or. ( !Empty(M->GU9_NRREG) .And. GU9->GU9_NRREG <> M->GU9_NRREG)
				_cFilial	:= FwxFilial("GU9") 
				_cNrReg 	:= M->GU9_NRREG 
			ElseIf !Empty(M->GU9_NRREG) .And. GU9->GU9_NRREG == M->GU9_NRREG
				_cFilial	:= FwxFilial("GU9") 
				_cNrReg 	:= M->GU9_NRREG 
			Endif
		Endif	
		If !Empty(_cNrReg)
			GU9->(DbSetOrder(1))  //GUH_FILIAL+GUH_CCUSTO 
			GU9->(DbSeek(_cFilial+_cNrReg))
		Endif
		_nRecno := GU9->(Recno())
		GU9->(DbGoto(_nReg))
	*/	
	If _cTabela == "GUA"   //CIDADE
		_nReg := GUA->(Recno())
		GUA->(DbSetOrder(1))//GUA_FILIAL+GUA_NRREG+GUA_NRCID
		_nPos 		:= 2
		_nLinha		:= _OOBJ:AALLSUBMODELS[2]:NLINE	
		_cFilial 	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][1]
		_cNrReg  	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][2]
		_cNrRcID  	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][3]
		If Empty(_cNrRcID)
			Break
		Endif
		GUA->(DBSEEK(_cFilial+_cNrReg+_cNrRcID))
		_nRecno := GUA->(Recno())
		GUA->(DbGoto(_nReg))

	ElseIf _cTabela == "GUL"   //CEP
		_nReg := GUL->(Recno())
		GUL->(DbSetOrder(1)) //GUL_FILIAL+GUL_NRREG+GUL_CEPINI   	
		_nPos 		:= 3
		_nLinha		:= _OOBJ:AALLSUBMODELS[2]:NLINE 
		_cFilial 	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][1]
		_cNrReg  	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][3]
		_cNrCEP  	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][4]
		If Empty(_cNrCEP)
			Break
		Endif
		GUL->(DbSeek(_cFilial+_cNrReg+_cNrCEP))
		_nRecno := GUL->(Recno())
		GUL->(DbGoto(_nReg))
	ElseIf _cTabela == "GVR"   //CEP
		_nReg := GVR->(Recno())
		GVR->(DbSetOrder(1)) //GVR_FILIAL+GVR_NRREG+GVR_NRREGR    	
		_nPos 		:= 4
		_nLinha		:= _OOBJ:AALLSUBMODELS[2]:NLINE 
		_cFilial 	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][1]
		_cNrReg  	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][3]
		_cRegiao  	:= _OOBJ:AALLSUBMODELS[_nPos]:ADATAMODEL[_nLinha][1][1][4]	
		If Empty(_cNrRcID)
			Break
		Endif
		GVR->(DBSEEK(_cFilial+_cNrReg+_cNrRcID))
		_nRecno := GVR->(Recno())
		GVR->(DbGoto(_nReg))

	Endif
	U_ZGENAUDIT(_cTabela, _nRecno) 

End Sequence
RestArea(_aArea)
Return Nil


