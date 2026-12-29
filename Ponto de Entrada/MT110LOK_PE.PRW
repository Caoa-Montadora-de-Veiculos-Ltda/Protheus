#INCLUDE "PROTHEUS.CH"
/*
=====================================================================================
Programa.:              ZCOMR001
Autor....:              Denis Amaral Galvani
Data.....:              20/05/19
Descricao / Objetivo:   Relatorio - Pedido de Compra
Doc. Origem:            GAP_COM007 - Customizar impressão do PC conforme layout da
						ISO enviado. O layout considerado deve ser o do SAP.
Solicitante:            CAOA
Uso......:              Pedido de Compra > Browse > Outras Acoes > Impr.PC.CAOA
Obs......:              Modelo especifico. Padrao CAOA. Modelo atual SAP
=====================================================================================
*/
User Function MT110LOK()

	//MIT031 ID244 - o CMV_TESINT passou a ser lido na U_F0124401("FILEXC")
	Local _nPosIC     := 0

	lRet := PARAMIXB[1]
	
	_cRt := aCols[n, aScan(aHeader,{|x| Alltrim(x[2]) == 'C1_RATEIO'})]
	_cCC := aCols[n, aScan(aHeader,{|x| Alltrim(x[2]) == 'C1_CC'})]
	_cProd := aCols[n, aScan(aHeader,{|x| Alltrim(x[2]) == 'C1_PRODUTO'})]
	_cClasf := aCols[n, aScan(aHeader,{|x| Alltrim(x[2]) == 'C1_XTPSC'})]
	_cMovEst := aCols[n, aScan(aHeader,{|x| Alltrim(x[2]) == 'C1_XMOVEST'})]
	_cDesatv := aCols[n, aScan(aHeader,{|x| Alltrim(x[2]) == 'C1_XDESATV'})]

	If lRet .And. Empty(_cCC) .And. _cRt <> "1" 
	    lRet := .F.
	    MsgSTop("Informe o Centro de Custo ou Rateio")
	EndIf

    If lRet .And. !(Empty(_cCC)) .And. _cRt != "1"
        lRet := U_CMVDCOM02(_cCC, .T.)
    EndIf

	//GAP051 - Campo Classificacao (C1_XTPSC) 
	If lRet
        lRet := U_F0105102(_cProd,_cClasf)
    EndIf
	//GAP051 - Campo Classificacao (C1_XTPSC) 

	//Nao permite avancar a linha da Solicitacao de Compras quando o item
	//for de Uso e Consumo e o Gera Estoque (C1_XMOVEST) nao estiver preenchido, ou
	//for de Ativo e o Cont. Unitar (C1_XDESATV) nao estiver preenchido
	// ID 237 - Edson Bella - TOTVS
	// MIT031 ID244 - 13/11/2026 - codigos pela U_F0124401 (lista de 6, e-mail de 13/11 17:21): Gera Estoque no 2 e no 5 (era o 4);
	// Cont. Unitar no 1 (era o 2).
	// Mantida a excecao das filiais do CMV_TESINT para o Gera Estoque.

	If lRet
		If !U_F0124401("FILEXC", AllTrim(xFilial()))
			If U_F0124401("GERAEST", _cClasf) .And. Empty(_cMovEst)
				lRet := .F.
				Help(Nil, Nil, "MT110LOK", Nil, "Verificar o campo Gera Estoque.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
					{"Informar Gera Estoque para a classificacao " + AllTrim(_cClasf) + " - " + U_F0124401("DESCR", _cClasf) + "."})
			End
		End

		If lRet .And. U_F0124401("CONTUNIT", _cClasf) .And. Empty(_cDesatv)
			lRet := .F.
			Help(Nil, Nil, "MT110LOK", Nil, "Verficar o campo Cont. Unitar", 1, 0, Nil, Nil, Nil, Nil, Nil,;
				{"Informar Cont. Unitar"})
		End

		// MIT031 ID244 - Ordem Interna = Item Contabil (C1_ITEMCTA), obrigatoria nas classificacoes 1 a 4 (U_F0124401)
		If lRet .And. !aCols[n, Len(aHeader) + 1]
			_nPosIC := aScan(aHeader,{|x| Alltrim(x[2]) == 'C1_ITEMCTA'})
			lRet := U_F0124401("VALIDOI", _cClasf, "SC1", IIf(_nPosIC > 0, aCols[n, _nPosIC], Nil), _cRt)
		End

	End

Return(lRet)
