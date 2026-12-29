//-------------------------------------------------------------------
/*/{Protheus.doc} EIC08M
Ponto de entrada da rotina em MVC
@return xRet, Retorna o resultado da operação
/*/
//-------------------------------------------------------------------
User function EIC08M()
	Local aParam := PARAMIXB
	Local xRet := .T.
	//local nOper
	Local oObj := ''
	Local cIdPonto := ''
	Local cIdModel := ''

	//variaveis para abertura do parametros.
	

	If aParam <> NIL
		oObj := aParam[1]
		cIdPonto := aParam[2]
		cIdModel := aParam[3]

		If cIdPonto == "MODELPRE"
			// Antes da alteração de qualquer campo do modelo
			// Adicione o código para MODELPRE aqui
			xRet := .T.

		ElseIf cIdPonto == 'MODELPOS'
			// Na validação total do modelo
			// Adicione o código para MODELPOS aqui
			xRet := .T.

		ElseIf cIdPonto == 'FORMPRE'
			// Antes da alteração de qualquer campo do formulário
			// Adicione o código para FORMPRE aqui



			//Valida se o modelo está ativo
			xRet := .T.

		ElseIf cIdPonto == 'FORMPOS'
			// Na validação total do formulário
			// Adicione o código para FORMPOS aqui
			xRet := .T.

		ElseIf cIdPonto == 'FORMLINEPRE'
			// Antes da alteração da linha do formulário FWFORMGRID
			// Adicione o código para FORMLINEPRE aqui
			xRet := .T.

		ElseIf cIdPonto == 'FORMLINEPOS'
			// Na validação total da linha do formulário FWFORMGRID
			// Adicione o código para FORMLINEPOS aqui
			xRet := .T.

		ElseIf cIdPonto == 'MODELCOMMITTTS'
			// Após a gravação total do modelo e dentro da transação
			// Adicione o código para MODELCOMMITTTS aqui

		ElseIf cIdPonto == 'MODELCOMMITNTTS'

		//	titEic(_num,_natureza,_forne,_emissao,_vencto,_valor)

		ElseIf cIdPonto == 'FORMCOMMITTTSPRE'
			// Antes da gravação da tabela do formulário
			// Adicione o código para FORMCOMMITTTSPRE aqui

		ElseIf cIdPonto == 'FORMCOMMITTTSPOS'
			// Após a gravação da tabela do formulário
				/*nOper := oObj:nOperation
			//Se for inclusão
			If nOper == 3
				xRet := u_titEic()
			EndIf */
			

		ElseIf cIdPonto == 'MODELCANCEL'
			// No cancelamento do botão
			// Adicione o código para MODELCANCEL aqui
			xRet := .T.

		ElseIf cIdPonto == 'BUTTONBAR'
		


		ElseIf cIdPonto == 'MODELVLDACTIVE'
			// Na ativação do modelo
			
			
		EndIf





	EndIf



Return xRet
