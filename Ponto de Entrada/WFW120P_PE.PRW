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
	Local   cPedido     := PARAMIXB
	Local   aArea	    := SC7->(GetArea())
	Local   oWsdl       := TWsdlManager():New()
	Private cFUsuario   := SuperGetMV("ES_XFLUIG1", .F., "integrador")
	Private cFSenha     := SuperGetMV("ES_XFLUIG2", .F., "integrador")
	Private cFEmpresa   := SuperGetMV("ES_XFLUIG4", .F., "1"         )
	Private cFIdUsuario := SuperGetMV("ES_XFLUIG3", .F., "integrador")
	Private cFNumFluig  := Alltrim(SC7->C7_XFLUIG5)  //Determina o processo se pedido ou solicitacao.
	Private cFMensagem  := "Pedido cancelado pelo Usuario Protheus"

	If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
		If INCLUI //.or. ALTERA
			Begin Sequence

				//Linha nova
				oWsdl:lSSLInsecure := .T.
				U_ZFLUIF02(cEmpAnt,cFilAnt)

			End Sequence
		Endif

		IF cCPY .and. !INCLUI
			dBselectArea('SC7')
			SC7->(DBSetOrder(1))
			SC7->(MsSeek(cPedido))
			If cPedido == (SC7->C7_FILIAL + SC7->C7_NUM)
				While SC7->(!Eof()) .and. cPedido == (SC7->C7_FILIAL + SC7->C7_NUM)
					If SC7->(RecLock("SC7", .F.))
					   SC7->C7_XFLUIG1 := "N"
					   SC7->(MsUnLock())
					EndIf
					
					SC7->(DBSkip())
				End
			ENDIF

			Begin Sequence

				oWsdl:lSSLInsecure := .T.
				U_ZFLUIF02(cEmpAnt,cFilAnt)

			End Sequence

		Endif
	EndIF

	RestArea(aArea)
Return .T.
