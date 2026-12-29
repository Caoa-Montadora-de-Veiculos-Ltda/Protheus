#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} MT103IPC
Ponto de Entrada do MATA103 (Documento de Entrada) disparado apos a
importacao dos itens do Pedido de Compra (SC7) para o Documento de
Entrada / Pre Nota de Entrada.

Finalidade nesta customizacao: replicar o conteudo dos campos
customizados do item do Pedido de Compra (C7_XTPSC e C7_XMOVEST) para
os campos correspondentes do item da grade customizada DKD
(DKD_XTPSC e DKD_XMOVES), linha a linha, no momento em que a nota e
vinculada a um PC.

Pre-condicoes:
- O alias SC7 deve estar posicionado no item de origem no momento do
  disparo (comportamento padrao do MT103IPC no MATA103).
- aHeadDKD / ACOLSDKD (estrutura paralela de GetDados da grade DKD)
  devem estar carregados e a linha (nLine) recebida via PARAMIXB deve
  corresponder ao indice de ACOLSDKD.

@type   function
@author Edson Bella
@since  2026.08.31
/*/
User Function MT103IPC()

	Local nLine       := PARAMIXB[01]
	Local nPosXTpSC   := aScan(aHeadDKD, {|x| AllTrim(x[2]) == "DKD_XTPSC" })
	Local nPosXMoves  := aScan(aHeadDKD, {|x| AllTrim(x[2]) == "DKD_XMOVES"})

	If ValType(nLine) == "N" .And. nLine > 0 .And. nLine <= Len(ACOLSDKD)

		If nPosXTpSC > 0 .And. !(SC7->(FieldPos("C7_XTPSC")) == 0)
			ACOLSDKD[nLine, nPosXTpSC]  := SC7->C7_XTPSC
		EndIf

		If nPosXMoves > 0 .And. !(SC7->(FieldPos("C7_XMOVEST")) == 0)
			ACOLSDKD[nLine, nPosXMoves] := SC7->C7_XMOVEST
		EndIf

	EndIf

    If FindFunction("U_F0122609")
        U_F0122609(paramIXB[1]) //Item Atual
    EndIf

Return Nil
