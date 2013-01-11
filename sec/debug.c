#define UART0_ADDR	0x02530c00

struct uart_regs {
	unsigned int rbr;		/* 0 */
	unsigned int ier;		/* 1 */
	unsigned int fcr;		/* 2 */
	unsigned int lcr;		/* 3 */
	unsigned int mcr;		/* 4 */
	unsigned int lsr;		/* 5 */
	unsigned int msr;		/* 6 */
	unsigned int spr;		/* 7 */
};

struct uart_regs *uart0 = (struct uart_regs *)UART0_ADDR;

void skern_putc(unsigned char c)
{
	while((uart0->lsr & 0x20) == 0);
	uart0->rbr = c;
}

void skern_puts(char *str)
{
	for (; *str != '\0'; str++ )
		skern_putc(*str);
}
