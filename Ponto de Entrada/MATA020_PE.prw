#Include "TOTVS.ch"

/*
===================================================================================
Programa.:              CUSTOMERVENDOR
Autor....:              CAOA - Valter Carvalho
Data.....:              28/04/2020
Descricao:	Ponto de entrada do cadastro de fornecedor
Historico:	14/04/2026,	Plinio Ribeiro,	Ajustes ID-134 + Melhorias
			16/12/2026,	Joni,			Merge com Produção: validação do código e da loja na digitação (ZCOMF020)
			16/12/2026,	Joni,			Loja do fornecedor aceita letras na inclusão, como em Produção (GAP651)
Solicit..:	Antonio Marcio
===================================================================================
*/
User Function CUSTOMERVENDOR()

    Local aParam 	:= PARAMIXB
	Local aArea	  	:= GetArea()
	Local xRet	  	:= .T.
	Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
	Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
    Local oObj 		As Object
    Local cIdPonto 	As Character
    Local cIdModel	As Character
	Local nOpc		As Numeric

	Local cAlias	As Character
	Local cQuery	As Character

    If aParam <> Nil

        oObj 		:= aParam[1]
        cIdPonto 	:= aParam[2]
        cIdModel	:= aParam[3]
		nOpc 		:= oObj:GetOperation()

		Do Case

			// Na ativação do modelo (Retorno: Requer um retorno lógico.)
			//Case cIdPonto == 'MODELVLDACTIVE'

			// Antes da alteração de qualquer campo do modelo. (Retorno: Requer um retorno lógico.)
			//Case cIdPonto == 'MODELPRE'

			// Na validação total do modelo. (Retorno: Requer um retorno lógico.)
			//Case cIdPonto == 'MODELPOS'

			// Antes da alteração de qualquer campo do formulário. (Retorno: Requer um retorno lógico.)
			//Merge com Produção 16/12/2026: validação do código e da loja reativada; o retorno volta ao cadastro
			Case cIdPonto == 'FORMPRE'
				If PARAMIXB[4] == "SETVALUE"
					If xRet
						If FindFunction("U_ZCOMF020")
							xRet :=  U_ZCOMF020()
						Endif
					Endif				
				EndIf
			// Na validação total do formulário. (Retorno: Requer um retorno lógico.)
			Case cIdPonto == 'FORMPOS'

				//PCCRFO - 14/04/2026 - Validação A2_COD e A2_LOJA - GAP474 (Inclusão)
				If nOpc == 3

					If !(xRet := isNumber(AllTrim(oObj:GetValue("A2_COD"))))
						Help(,,"A2_COD",,,1,0,,,,,,{"Preenchimento inválido, deve conter caracteres numéricos apenas."})
					ElseIf !(xRet := Len(AllTrim(oObj:GetValue("A2_COD"))) == GetSX3Cache("A2_COD", "X3_TAMANHO"))
						Help(,,"A2_COD",,,1,0,,,,,,{"Preenchimento inválido, deve conter " + cValToChar(GetSx3Cache("A2_COD", "X3_TAMANHO")) + " caracteres."})
					EndIf

					If xRet
						//Merge com Produção 16/12/2026: a loja aceita letras (GAP651); continua exigindo o tamanho completo
						If !(xRet := Len(AllTrim(oObj:GetValue("A2_LOJA"))) == GetSX3Cache("A2_LOJA", "X3_TAMANHO"))
							Help(,,"A2_LOJA",,,1,0,,,,,,{"Preenchimento inválido, deve conter " + cValToChar(GetSx3Cache("A2_LOJA", "X3_TAMANHO")) + " caracteres."})
						EndIf
					EndIf

				EndIf	

				//PCCRFO - 14/04/2026 - Validacao TAXID - ID 134 (Inclusão ou Alteração)
				If nOpc == 3 .Or. nOpc == 4 .And. cIdModel == "SA2MASTER"
				
					If xRet .And. oObj:GetValue("A2_EST") == "EX"
					
						If !(xRet:=oObj:GetValue("A2_PAIS")<>"105")
							Help(,,"A2_EST",,,1,0,,,,,,{"Preenchimento inválido, utilizar somente para outros países."})

						ElseIf !(xRet:=!Empty(oObj:GetValue("A2_XTAXID")))
							Help(,,"A2_XTAXID",,,1,0,,,,,,{"Preenchimento obrigatório para Fornecedores estrangeiros."})
					
						Else
					
							cQuery	:= 	"SELECT A2_COD, A2_LOJA, A2_NOME, A2_END FROM " +RetSqlName("SA2") + " "
							cQuery 	+= 	"WHERE D_E_L_E_T_ = ? AND A2_FILIAL = ? AND A2_XTAXID = ? "
							cQuery 	+= 	"AND A2_PAIS = ? AND CONCAT(A2_COD,A2_LOJA) <> ?"
					
							cAlias  := 	MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',xFilial("SA2"),oObj:GetValue("A2_XTAXID"),;
										oObj:GetValue("A2_PAIS"),oObj:GetValue("A2_COD")+oObj:GetValue("A2_LOJA")})
					
							While (cAlias)->(!Eof()) .And. xRet
								If ((cAlias)->(A2_NOME+A2_END) == oObj:GetValue("A2_NOME")+oObj:GetValue("A2_END")) .Or. ;
									(cAlias)->A2_NOME <> oObj:GetValue("A2_NOME")
									Help(,,"A2_XTAXID",,,1,0,,,,,,{"Tax ID já cadastrada. Preencha com outra informação."})
									xRet := .F.
								EndIf						
								(cAlias)->(DbSkip())
							End
					
							(cAlias)->(DbCloseArea())
					
						EndIf
					
					ElseIf xRet .And. !(xRet:=Empty(oObj:GetValue("A2_XTAXID")))
						Help(,,"A2_XTAXID",,,1,0,,,,,,{"Preenchimento inválido, utilizar somente para Fornecedores estrangeiros."})
					
					EndIf

				EndIf

			// Antes da alteração da linha do formulário FWFORMGRID. (Retorno: Requer um retorno lógico.)
			//Case cIdPonto == 'FORMLINEPRE'

			// Na validação total da linha do formulário FWFORMGRID. (Retorno: Requer um retorno lógico.)
			//Case cIdPonto == 'FORMLINEPOS'

			// Após a gravação total do modelo e dentro da transação. (Retorno: Requer um retorno lógico.)
			//Case cIdPonto == 'MODELCOMMITTTS' 

			// Após a gravação total do modelo e fora da transação. (Retorno: Não requer retorno)
			//Case cIdPonto == 'MODELCOMMITNTTS'

			// Antes da gravação da tabela do formulário. (Retorno: Não requer retorno)
			Case cIdPonto == 'FORMCOMMITTTSPRE'

			// Após a gravação da tabela do formulário. (Retorno: Não requer retorno)
			Case cIdPonto == 'FORMCOMMITTTSPOS' 

				//PCCRFO - 14/04/2026 - Inclusão, Alteração ou Exclusão
				If nOpc == 3 .Or. nOpc == 4 .Or. nOpc == 5 
					If ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
						U_ZF10GENSAP("SA2",M->A2_COD+M->A2_LOJA,"A2_XCDSAP",nOpc)
						U_ZWSR014(M->A2_COD, M->A2_LOJA)
					EndIf	
				EndIf

			// No cancelamento do botão. (Retorno: Requer um retorno lógico.)
			//Case cIdPonto == 'MODELCANCEL'

			//Para a inclusão de botões na ControlBar.
			//Case cIdPonto == 'BUTTONBAR'

		EndCase

	EndIf

	RestArea(aArea)

Return(xRet)


/*
=====================================================================================
Programa.:	isNumber
Autor....:  CAOA - Valter Carvalho
Data.....:  28/04/2020
Descricao:  Testa se a String contem somente caracteres numericos
Historico:	14/04/2026,	Plinio Ribeiro,	Melhorias
Solicit..:  Antonio Marcio
=====================================================================================
*/
Static Function isNumber(cStr)

    Local cPos	:= 0
    Local lRet  := .T.

    While lRet .And. ++cPos <= Len(cStr)
		lRet := Substr(cStr, cPos, 1) $ "0123456789"
    End

Return lRet
