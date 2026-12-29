#INCLUDE "TOTVS.CH"

/*
=====================================================================================
Programa.:              F0100501
Autor....:              Gilvan Reis
Data.....:              29/05/25
Descricao / Objetivo:   Grava campos SN1 de acordo com cofig de TES
Doc. Origem:
Solicitante:            Compras
Uso......:              CAOA Montadora de Veiculos
Obs......:
@history.:              RRD - TOTVS gravação em cmapos SN1 pelo chamado 000824
@history.:              10/11/2026 - Odair Junior - Chamado 000956 - Bem em Construção (N1_SLBMCON)
                        carregado com o item contábil da NF somente quando o Tipo Ativo da tela
                        for "03", independente de a TES ser componente. Item do Bem em Construção
                        (N1_CDCONTR) não é mais carregado na tela (o PE AF240CLA grava "0001"
                        após a confirmação quando o tipo for "03").
@history.:              14/12/2026 - Joni - Chamado 001072 - Bem em Construção (N1_SLBMCON) não é mais
                        carregado na tela; N1_SLBMCON e N1_CDCONTR ficam para o Agrupamento de Bem em
                        Construção padrão.
=====================================================================================
*/
User Function F0100501(_Doc,_Serie,_Forn,_loja,_Prod,_Item,_oObj)

	Local aAreaSD1 := SD1->(FWGetArea())
	Local aAreaSF4 := SF4->(FWGetArea())

	SD1->(DbSetOrder(1))
	If SD1->(DbSeek(xFilial("SD1") + _Doc + _Serie + _Forn + _loja + _Prod + _Item))

		SF4->(dbSetOrder(1))
		IF SF4->(MsSeek(xFilial("SF4")+SD1->D1_TES))
			// .AND. SF4->F4_PISCOF == "3" Essa validação foi retirada da regra no chamado 000703
			If SF4->F4_ATUATF == "S" .AND. SF4->F4_PISCRED == "1"

				_oObj:LoadValue( 'SN1MASTER' ,"N1_ORIGCRD", "0")
				_oObj:LoadValue( 'SN1MASTER' ,"N1_CALCPIS", "1" )
				_oObj:LoadValue( 'SN1MASTER' ,"N1_UTIPATR", "1" )
				_oObj:LoadValue( 'SN1MASTER' ,"N1_DETPATR", "06")
				_oObj:LoadValue( 'SN1MASTER' ,"N1_CODBCC" , "10")
				_oObj:LoadValue( 'SN1MASTER' ,"N1_CSTPIS",  SF4->F4_CSTCOF) //chamado 824
				_oObj:LoadValue( 'SN1MASTER' ,"N1_CSTCOFI", SF4->F4_CSTCOF) //chamado 824		
				_oObj:LoadValue( 'SN1MASTER' ,"N1_ALIQPIS", SD1->D1_ALQIMP6) //chamado 824 D1_ALIQPIS
				_oObj:LoadValue( 'SN1MASTER' ,"N1_ALIQCOF", SD1->D1_ALQIMP5)
				_oObj:LoadValue( 'SN1MASTER' ,"N1_CBCPIS ", "1")

			Endif

		Endif

		// Chamado 001072 - O Bem em Construção (N1_SLBMCON) não é mais carregado na tela com o item contábil
		// da NF no Tipo Ativo "03" (ID245 / chamado 000956), nem o Item do Bem em Construção (N1_CDCONTR):
		// esses campos ficam para o processo padrão de Agrupamento de Bem em Construção.
	Endif

	FWRestArea(aAreaSD1)
	FWRestArea(aAreaSF4)

Return Nil
