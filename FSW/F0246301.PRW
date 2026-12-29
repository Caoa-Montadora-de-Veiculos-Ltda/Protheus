#Include "Totvs.ch"

/*/{Protheus.doc} F0246301
Preenche o frete do contrato antes do calculo da base do ICMS no fluxo automatico via contratos
@type Function
@author Leonardo Barboza Ribeiro Leite
@since 16/12/2025
@version 1.0
@return Variant, Sempre nulo
@example
U_F0246301()
/*/
User Function F0246301() as variant

	Local aArea        := fwGetArea()                                  as array
	Local aCNEArea     := CNE->(GetArea())                             as array
	Local aCXNArea     := CXN->(GetArea())                             as array
	Local aCNDArea     := CND->(GetArea())                             as array
	Local l120Auto     := IIf(Type("l120Auto") <> 'U' , l120Auto, .F.) as logical
	Local lViaContrato := .F.                                          as logical
	Local nPosFrete    := 0                                            as numeric
	Local nPosDespesa  := 0                                            as numeric
	Local nPosSeguro   := 0                                            as numeric
	Local nValFrete    := 0                                            as numeric
	Local nValDespesa  := 0                                            as numeric
	Local nValSeguro   := 0                                            as numeric
	Local cFilCNE      := ""                                           as character
	Local cFilCXN      := ""                                           as character
	Local cNumero      := ""                                           as character

	// Retorna o array de campos (pode ser modificado se necessario)
	Default aCpo       := {}

	// Verifica se esta na pilha de chamadas CNTA120 ou CNTA121
	lViaContrato := FwIsInCallStack("CNTA120") .Or. FwIsInCallStack("CNTA121") .or. FwIsInCallStack("CN121GRV")

	// Verifica se e fluxo automatico e se as variaveis globais necessarias estao disponiveis
	If lViaContrato .And. l120Auto .And.;
			Type("n") == "N" .And.;
			n > 0 .And.;
			Type("aHeader") == "A" .And.;
			Type("aCols") == "A" .And.;
			Type("aAutoCab") == "A" .And.;
			CND->(Used())

		// Busca as posicoes dos campos no aAutoCab
		nPosFrete  := aScan(aAutoCab,{|x| AllTrim(x[1]) == "C7_FRETE"})
		nPosDespesa:= aScan(aAutoCab,{|x| AllTrim(x[1]) == "C7_DESPESA"})
		nPosSeguro := aScan(aAutoCab,{|x| AllTrim(x[1]) == "C7_SEGURO"})

		// Pega o valor do frete do aAutoCab
		If nPosFrete > 0 .And. Len(aAutoCab) >= nPosFrete
			If ValType(aAutoCab[nPosFrete][2]) == "N"
				nValFrete := aAutoCab[nPosFrete][2]
			Else
				nValFrete := Val(aAutoCab[nPosFrete][2])
			EndIf
		EndIf

		// Se o frete for 0, busca da tabela CNE usando os dados da CND posicionada
		If nValFrete == 0 .And. !Empty(CND->CND_CONTRA + CND->CND_REVISA + CND->CND_NUMMED)

			// Busca os itens da medicao (CNE)
			// Indice: CNE_FILIAL+CNE_CONTRA+CNE_REVISA+CNE_NUMERO+CNE_NUMMED+CNE_ITEM
			// CNE_NUMERO = numero da planilha (CXN_NUMPLA)
			// CNE_NUMMED = numero da medicao (CND_NUMMED)
			cFilCNE := xFilial("CNE")
			cFilCXN := xFilial("CXN")
			CNE->(DbSetOrder(1)) // CNE_FILIAL+CNE_CONTRA+CNE_REVISA+CNE_NUMERO+CNE_NUMMED+CNE_ITEM

			// Primeiro busca as planilhas marcadas na CXN
			CXN->(DbSetOrder(1)) // CXN_FILIAL+CXN_CONTRA+CXN_REVISA+CXN_NUMMED+CXN_NUMPLA

			If CXN->(DbSeek(cFilCXN+CND->CND_CONTRA+CND->CND_REVISA+CND->CND_NUMMED))
				While CXN->(!Eof()) .And.;
						CXN->CXN_FILIAL == cFilCXN .And.;
						CXN->CXN_CONTRA == CND->CND_CONTRA .And.;
						CXN->CXN_REVISA == CND->CND_REVISA .And.;
						CXN->CXN_NUMMED == CND->CND_NUMMED

					cNumero := CXN->CXN_NUMPLA // Numero da planilha

					// Busca os itens da planilha na CNE
					If CNE->(DbSeek(cFilCNE+CND->CND_CONTRA+CND->CND_REVISA+cNumero+CND->CND_NUMMED))
						// Percorre os itens da planilha para somar os valores
						While CNE->(!Eof()) .And.;
								CNE->CNE_FILIAL == cFilCNE .And.;
								CNE->CNE_CONTRA == CND->CND_CONTRA .And.;
								CNE->CNE_REVISA == CND->CND_REVISA .And.;
								CNE->CNE_NUMERO == cNumero .And.;
								CNE->CNE_NUMMED == CND->CND_NUMMED

							// Soma os valores de frete, despesa e seguro dos itens
							If CNE->(FieldPos("CNE_FRETE")) > 0
								nValFrete += CNE->CNE_FRETE
							EndIf

							If CNE->(FieldPos("CNE_DESPES")) > 0
								nValDespesa += CNE->CNE_DESPES
							EndIf

							If CNE->(FieldPos("CNE_SEGURO")) > 0
								nValSeguro += CNE->CNE_SEGURO
							EndIf

							CNE->(DbSkip())
						EndDo
					EndIf

					CXN->(DbSkip())
				EndDo
			EndIf

			// Atualiza o aAutoCab com os valores somados da CNE
			If nPosFrete > 0 .And. nValFrete > 0
				aAutoCab[nPosFrete][2] := nValFrete
			EndIf

			// If nPosDespesa > 0 .And. nValDespesa > 0
			// 	aAutoCab[nPosDespesa][2] := nValDespesa
			// EndIf

			// If nPosSeguro > 0 .And. nValSeguro > 0
			// 	aAutoCab[nPosSeguro][2] := nValSeguro
			// EndIf

		EndIf

		// Se tem frete, preenche no item antes do calculo fiscal
		If nValFrete > 0 .And. MaFisFound("IT",n)
			MaFisAlt("IT_FRETE", nValFrete, n)
		EndIf

	EndIf

	RestArea(aCNEArea)
	RestArea(aCXNArea)
	RestArea(aCNDArea)
	fwRestArea(aArea)

Return (Nil)
