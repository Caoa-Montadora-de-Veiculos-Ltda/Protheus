#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} FINA010
Ponto de Entrada em MVC Naturezas
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 18/03/2026
			Implementado pois não possui PE no principal abrira quando visualizar, alterar
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function FINA010()
	Local _aArea        := FWGetArea()                              As Array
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
			Case _cIdPonto == "MODELCOMMITTTS"	//Chamada após a gravação total do modelo e dentro da transação			

			/* 
			+------------------------------------+
			| Denis Rodrigues - 21/08/2026       |	
			| GAP 232 - Integração Patrimonial   |
			| Trecho para gravação dos campos de |
			| controle de integração da Natureza |
			+------------------------------------+ */
			If ALTERA
				SED->ED_XCTRRM := "A"
				SED->ED_XDATRM := CtoD("//")
			ElseIf !ALTERA .And. !INCLUI	
				SED->ED_XCTRRM := "X"
				SED->ED_XDATRM := CtoD("//")
			EndIf 
			Case _cIdPonto == "MODELCOMMITNTTS" 	//Após a gravação total do modelo e fora da transação.
			Case _cIdPonto == "FORMCOMMITTTSPRE"	//Chamada antes da gravação da tabela do formulário			
			Case _cIdPonto == "FORMCOMMITTTSPOS"	//Chamada após a gravação da tabela do formulário			
			Case _cIdPonto == "MODELCANCEL"		//Cancelamento			
			Case _cIdPonto == "BUTTONBAR"		//Adicionar botao
				//Criar um botão na barra de botões da rotina
				_xRet := {{"Audit Trail", "Audit Trail", {| |  U_ZGENAUDIT("SED", SED->(Recno())) }}}
		End Case

	End Sequence

	FWRestArea(_aArea)

Return _xRet
