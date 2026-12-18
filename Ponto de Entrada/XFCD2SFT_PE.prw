#Include "Protheus.ch"

/*
=====================================================================================
Programa.:              PE_XFCD2SFT
Autor....:              TOTVS
Data.....:              25/08/2019
Descricao / Objetivo:   PE para alterar o CD2_MODBC = 0 -  Preço de Maximo
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Montadora de Veiculos
Obs......:              
=====================================================================================
*/
User Function XFCD2SFT()

Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) // GAP474 - ANAPOLIS

If ( AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
	zFMontadora()
EndIf

Return()

/*
=====================================================================================
Programa.:              ZExecMont
Autor....:              TOTVS
Data.....:              03/02/2022
Descricao / Objetivo:   Executa o P.e. empresa Montadora
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Montadora de Veiculos
Obs......:              
=====================================================================================
*/
Static Function zFMontadora()

	Local aAreaAtu  := GetArea()
	Local cDoc      := CD2->CD2_DOC
	Local cSerie    := CD2->CD2_SERIE
	Local cCli      := CD2->CD2_CODCLI
	Local cLoja     := CD2->CD2_LOJCLI
	Local aAreaCD2  := CD2->(GetArea())
	Local aAreaSD2  := SD2->(GetArea())
	Local aAreaSD1  := SD1->(GetArea())

	SD2->(dbSetOrder(3))
	SD1->(dbSetOrder(1))
	SB1->(dbSetOrder(1))
	SF4->(dbSetOrder(1))

	If Empty(cCli)
		cCli      := CD2->CD2_CODFOR
		cLoja     := CD2->CD2_LOJFOR
		nRecCD2   := CD2->(RecNo())
		cChaveCD2 := "CD2->(CD2_FILIAL+CD2_TPMOV+CD2_SERIE+CD2_DOC+CD2_CODFOR+CD2_LOJFOR)"		
		CD2->(dbSetOrder(2))
		CD2->(DBGoTo(nRecCD2))
	Else
		cChaveCD2 := "CD2->(CD2_FILIAL+CD2_TPMOV+CD2_SERIE+CD2_DOC+CD2_CODCLI+CD2_LOJCLI)"
	EndIf

	If CD2->CD2_TPMOV == "S"
		CD2->(DBGoTop())
		If CD2->(MsSeek(FWxFilial("CD2")+"S"+cSerie+cDoc+cCli+cLoja))
			While !Eof() .And.;
				&(cChaveCD2) == FWxFilial("CD2")+"S"+cSerie+cDoc+cCli+cLoja

				If Alltrim(CD2->CD2_IMP) == "SOL"
					SB1->(MsSeek(FWxFilial("SB1")+CD2->CD2_CODPRO))
					If SB1->B1_GRUPO == "VEIA"
						If SD2->(MsSeek(FWxFilial("SD2")+CD2->(CD2_DOC+CD2_SERIE+cCli+cLoja+CD2_CODPRO+SUBSTR(CD2_ITEM,1,2))))
							SF4->(MsSeek(FWxFilial("SF4")+SD2->D2_TES))
							If SF4->F4_DUPLIC == "S"
								RecLock("CD2",.F.)
								CD2->CD2_MODBC := "0"
								CD2->(MsUnlock())
							Endif
						Endif
					Endif
				Endif

				CD2->(dbSkip())
			End
		EndIf
	Else
		CD2->(DBGoTop())
		If CD2->(MsSeek(FWxFilial("CD2")+"E"+cSerie+cDoc+cCli+cLoja))
			// MsgAlert("Achou a CD2 de Entrada")
			While CD2->(!Eof()) .And.;
				&(cChaveCD2) == FWxFilial("CD2")+"E"+cSerie+cDoc+cCli+cLoja
				
				// MsgAlert("Item " + FWxFilial("CD2")+"E"+cSerie+cDoc+cCli+cLoja)
				If CD2->CD2_TPMOV == "E" .And. Alltrim(CD2->CD2_IMP) == "SOL"
					// MsgAlert("Achou a CD2 de Entrada com IMP = SOL")
					SB1->(MsSeek(FWxFilial("SB1")+CD2->CD2_CODPRO))
					If SB1->B1_GRUPO == "VEIA"
						// MsgAlert("Achou o produto do grupo VEIA")
						If SD1->(MsSeek(FWxFilial("SD1")+CD2->(CD2_DOC+CD2_SERIE+cCli+cLoja+CD2_CODPRO+CD2_ITEM)))
							// MsgAlert("Achou a SD1 - " + CD2->(CD2_DOC+CD2_SERIE+cCli+cLoja+CD2_CODPRO+CD2_ITEM))
							If !Empty(SD1->D1_NFORI) // soh faz para devolucao de vendas
								// MsgAlert("Achou a SD1 com D1_NFORI preenchido")
								SF4->(MsSeek(FWxFilial("SF4")+SD1->D1_TES))
								If SF4->F4_DUPLIC == "S"
									RecLock("CD2",.F.)
									CD2->CD2_MODBC := "0"
									CD2->(MsUnlock())
								// Else
								// 	MsgAlert("Nao achou a SF4 com F4_DUPLIC = S")
								EndIf
							// Else
							// 	MsgAlert("Nao achou a SD1 com D1_NFORI preenchido")
							Endif	
						// Else
						// 	MsgAlert("Nao achou a SD1 - " + CD2->(CD2_DOC+CD2_SERIE+cCli+cLoja+CD2_CODPRO+CD2_ITEM))
						Endif
					// Else
					// 	MsgAlert("Nao achou o produto do grupo VEIA")
					Endif
				// Else
				// 	MsgAlert("Nao achou a CD2 de Entrada com IMP = SOL")
				Endif
				// MsgAlert("Pulando para o próximo item")
				CD2->(dbSkip())
			End
		// Else
		// 	MsgAlert("Nao achou a CD2 de Entrada")
		// 	MsgAlert("Chave procurada: " + FWxFilial("CD2")+"E"+cSerie+cDoc+cCli+cLoja)
		// 	MsgAlert("Chave atual: " + CD2->(IndexKey()))
		EndIf
	Endif

	RestArea(aAreaCD2)
	RestArea(aAreaAtu)
	RestArea(aAreaSD2)
	RestArea(aAreaSD1)
Return()
