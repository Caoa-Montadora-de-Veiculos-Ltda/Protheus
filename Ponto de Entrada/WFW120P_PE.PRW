#INCLUDE 'PROTHEUS.CH'

/*
{Protheus.doc} WFW120P
Ponto de entrada para zerar os campos do fluig na copia dos pedidos de compras.

@author  Sandro Ferreira
@version 1.0
@since   30/07/2021
@return  Nil  Sem retorno.
@sample
*/
User Function WFW120P()

	Local aArea	As Array

	aArea := GetArea()

	IntegFluig(PARAMIXB)

	If FindFunction("U_F0116704")
		U_F0116704()
	EndIf

	RestArea(aArea)

Return .T.

/*/{Protheus.doc} IntegFluig
rotina de integração fluig encapsulada em função para melhor controle de manutenção/execução.

@type	User Function
@author	Rafael Riego
@since	02/02/2026
@param	cPedido, character, filial + número do pedido (chave)
/*/
Static Function IntegFluig(cPedido As Character)

	Local aArea		As Array
	Local oWSDL		As Object

	Private cFEmpresa	As Character
	Private cFIdUsuario	As Character
	Private cFMensagem	As Character
	Private cFNumFluig	As Character
	Private cFSenha		As Character
	Private cFUsuario	As Character

	aArea := GetArea()

	//Id 559 - Parâmetro para desligar e ligar integrações com Fluig
	If GetMV("FS_L015591", .F., .F.) .And. GetMV("MV_KBFLUIG", .F., .F.) .And. (AllTrim(FwCodFil()) $ AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))) // GAP474 - ANAPOLIS
		cFEmpresa	:= GetMV("ES_XFLUIG4",,"1")
		cFIdUsuario	:= GetMV("ES_XFLUIG3",,"integrador")
		cFMensagem	:= "Pedido cancelado pelo Usuario Protheus"
		cFNumFluig	:= Alltrim(SC7->C7_XFLUIG5)  //Determina o processo se pedido ou solicitacao.
		cFSenha		:= GetMV("ES_XFLUIG2",,"integrador")
		cFUsuario	:= GetMV("ES_XFLUIG1",,"integrador")
		oWSDL		:= TWSDLManager():New()


		If INCLUI //.or. ALTERA
			Begin Sequence

				//Linha nova
				oWsdl:lSSLInsecure := .T.

				U_ZFLUIF02(cEmpAnt,cFilAnt)

			End Sequence
		Endif



		IF cCPY .and. !INCLUI
			dBselectArea('SC7')
			dbSetOrder(1)
			dbSeek(cPedido)
			If cPedido == (SC7->C7_FILIAL + SC7->C7_NUM)
				While !SC7->(Eof()) .and. cPedido == (SC7->C7_FILIAL + SC7->C7_NUM)
					If  SC7->( DbRLock(Recno()) )
						SC7->C7_XFLUIG1 := "N"
						SC7->( MsUnLock() )
					EndIf
					SC7->(DbSkip())
				End
			ENDIF

			Begin Sequence

				oWsdl:lSSLInsecure := .T.

				U_ZFLUIF02(cEmpAnt,cFilAnt)

			End Sequence

		Endif
	EndIF
	RestArea(aArea)

Return Nil
