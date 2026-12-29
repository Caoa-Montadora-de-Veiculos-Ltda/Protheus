#Include "Totvs.ch"

/*/{Protheus.doc} AF240BUT
    Ponto de entrada AF240BUT inclui botões na tela de Classificação de Compras.
@type    user function
@Autor   FSW - SP  
@since   21/04/2026
@version 12.1.2410
@return  aBotao
/*/
User Function AF240BUT()
    //Botão que serão adicionados
    Local aBotao := {}

    //Novo botão adicionado
    aBotao := { { "Classificação automática", "U_F02ATF12(.F.)" , 0 , 2 , ,.F.} }

Return aBotao
