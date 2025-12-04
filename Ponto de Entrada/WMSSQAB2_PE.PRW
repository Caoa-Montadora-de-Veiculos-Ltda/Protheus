#INCLUDE "PROTHEUS.CH"


/*

Ponto de entrada na classe WMSDTCSequenciaAbastecimento para consideração de 
outros tipos de estrutura para realizar o endereçamento.

O ponto de entrada WMSSQAB2 será executado na cláusula where do SQL 
de Endereçamento de Tipo de Estrutura dentro do programa WMSDTCSequenciaAbastecimento.

O retorno do ponto de entrada deverá conter os Tipos de Estruturas desejados para que sejam 
considerados no endereçamento, de acordo com o exemplo descrito nesse documento.

Para flexibilizar a utilização do mesmo, foram enviados os parâmetros de armazém e produto, caso haja a 
necessidade de que a regra seja aplicada apenas em casos específicos.

Atualmente são considerados os tipos abaixo:

1-Pulmao
2-Picking 62113001001
3-Cross Docking
4-Blocado
6-Blocado Fracionado
7-Produção
*/

User Function WMSSQAB2()
 
Local cRetTpEstr := PARAMIXB[1]
Local cLocal     := PARAMIXB[2]
Local cTm        := ""
//Local cProduto   := PARAMIXB[3]
Local cServico  := PARAMIXB[4]//"205" 

if type('__cTm') == 'C'
    cTm := __cTm
endif

If cLocal == 'PRD' .and. cServico == "205" // cTm == "007"
    cRetTpEstr := "%'7'%"
EndIf
 

Return cRetTpEstr
