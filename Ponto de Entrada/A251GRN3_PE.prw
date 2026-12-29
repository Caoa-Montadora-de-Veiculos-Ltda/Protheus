#Include "Totvs.ch"

/*/{Protheus.doc} A251GRN3
    Ponto de entrada da Aquisição por Transferência (ATFA251), executado na inclusão, para cada bem de destino,
    logo depois de o padrão gravar a SN1 e a SN3 e antes da SN4, com a SN1 posicionada no bem.

    Chamado 001048 - Data de classificação (N1_DTCLASS). O ATFA251 grava o bem de destino já classificado
    (N1_STATUS = "1"), inclusive o bem principal da opção "Agr. Bem Construc.", que sai de pendente, mas não
    grava a data. Aqui ela recebe a data-base, como na Classificação de Compras (ATFA240/ATFA012).
    O bem em construção (N1_BMCONTR = "1") sempre recebe a data deste agrupamento: se um agrupamento anterior
    foi cancelado, o padrão devolve o bem para pendente e não limpa a data antiga.
@type       user function
@author     Joni
@since      08/12/2026
@version    12.1.2510
@return     Nil
/*/
User Function A251GRN3()

	If SN1->N1_STATUS == "1" .And. (Empty(SN1->N1_DTCLASS) .Or. SN1->N1_BMCONTR == "1")
		RecLock("SN1", .F.)
		SN1->N1_DTCLASS := dDataBase
		SN1->(MsUnLock())
	EndIf

Return Nil
